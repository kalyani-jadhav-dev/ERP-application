package com.sms;

import java.io.*;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.sql.*;
import java.util.*;
import java.util.regex.*;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import javax.servlet.http.*;
import java.util.function.Function;
import com.sms.model.User;
import org.hibernate.Session;
import org.hibernate.Transaction;
import org.hibernate.query.Query;

/** Data access (Hibernate) + Razorpay + small helpers. EDIT the 5 config values below (or set env variables). */
public class DB {
    // ---------- CONFIG ----------
    static final String URL  = env("DB_URL",  "jdbc:postgresql://localhost:5432/sms_db");
    static final String USER = env("DB_USER", "postgres");
    static final String PASS = env("DB_PASS", "Kalyani@12345");           // <-- your postgres password
    public static final String RZP_KEY = env("RAZORPAY_KEY_ID", "rzp_test_U828p5cRro5PuF"); // <-- Razorpay TEST key id
    static final String RZP_SECRET = env("RAZORPAY_KEY_SECRET", "E1Y4AcDEZRaVQ74hJajhAR0u");    // <-- Razorpay TEST secret
    // ----------------------------

    static { ensureSchema(); }

    /** Closes Hibernate and its connection pool (called by PoolShutdown). */
    public static void shutdown() { HibernateUtil.shutdown(); }

    /** Safe to run every start: adds the newer columns/tables if your database is still on the old schema. */
    static void ensureSchema() {
        String[] ddl = {
            "ALTER TABLE users ADD COLUMN IF NOT EXISTS phone VARCHAR(15)",
            "ALTER TABLE users ADD COLUMN IF NOT EXISTS course VARCHAR(100)",
            "ALTER TABLE users ADD COLUMN IF NOT EXISTS semester VARCHAR(10)",
            "CREATE TABLE IF NOT EXISTS subjects(id SERIAL PRIMARY KEY, name VARCHAR(100) NOT NULL, code VARCHAR(20),"
          + " teacher_id INT NOT NULL REFERENCES users(id) ON DELETE CASCADE, UNIQUE(teacher_id, name))",
            "CREATE TABLE IF NOT EXISTS attendance(id SERIAL PRIMARY KEY, subject_id INT NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,"
          + " student_id INT NOT NULL REFERENCES users(id) ON DELETE CASCADE, att_date DATE NOT NULL,"
          + " status CHAR(1) NOT NULL CHECK (status IN ('P','A')), UNIQUE(subject_id, student_id, att_date))"
        };
        try (Session session = HibernateUtil.factory().openSession()) {
            session.doWork(c -> {
                try (Statement st = c.createStatement()) {
                    for (String q : ddl) st.execute(q);
                    st.execute(resource("/audit.sql"));        // audit_log table + triggers (idempotent)
                    st.execute(resource("/performance.sql"));  // indexes (idempotent)
                } catch (IOException e) { throw new SQLException(e); }
            });
        } catch (Exception e) {
            System.err.println("[SMS] schema auto-update failed: " + e.getMessage());
        }
    }

    /** Reads a text file from the classpath (WEB-INF/classes). */
    private static String resource(String name) throws IOException {
        try (InputStream is = DB.class.getResourceAsStream(name)) {
            if (is == null) throw new FileNotFoundException(name + " not found on classpath");
            try (Scanner sc = new Scanner(is, "UTF-8")) { return sc.useDelimiter("\\A").next(); }
        }
    }

    // ---------- audit logging: who is making the change? ----------
    private static final ThreadLocal<Integer> ACTOR = new ThreadLocal<>();
    private static final ThreadLocal<String> ACTOR_IP = new ThreadLocal<>();

    /** Called by AuthFilter for every request of a logged-in user (cleared again in a finally block). */
    public static void setActor(int userId, String ip) { ACTOR.set(userId); ACTOR_IP.set(ip); }
    public static void clearActor() { ACTOR.remove(); ACTOR_IP.remove(); }

    /**
     * Tells the audit triggers who is changing the data. Uses set_config(..., true) = valid only inside the
     * current transaction, so it can never leak to another user. Call it only inside a transaction.
     */
    public static void applyActor(Connection c) throws SQLException {
        Integer id = ACTOR.get();
        if (id == null) return;
        String ip = ACTOR_IP.get();
        try (PreparedStatement ps = c.prepareStatement("SELECT set_config('app.user_id', ?, true), set_config('app.ip', ?, true)")) {
            ps.setString(1, String.valueOf(id));
            ps.setString(2, ip == null ? "" : ip);
            ps.execute();
        }
    }

    /** Writes a login / logout / failed-login row (these are not table changes, so no trigger can do it). */
    public static void audit(Map<String, Object> user, String action, String ip, String email) {
        String e = email == null ? "" : (email.length() > 120 ? email.substring(0, 120) : email);
        String sql = "INSERT INTO audit_log(actor_id,actor_name,actor_role,ip_address,table_name,action,row_id,new_data) "
                   + "VALUES(?,?,?,?,'auth',?,?,jsonb_build_object('email', ?::text))";
        try (Session session = HibernateUtil.factory().openSession()) {
          session.doWork(c -> {
           try (PreparedStatement ps = c.prepareStatement(sql)) {
            Object id = user == null ? null : user.get("id");
            ps.setObject(1, id, Types.INTEGER);
            ps.setString(2, user == null ? null : String.valueOf(user.get("name")));
            ps.setString(3, user == null ? null : String.valueOf(user.get("role")));
            ps.setString(4, ip);
            ps.setString(5, action);
            ps.setString(6, id == null ? null : String.valueOf(id));
            ps.setString(7, e);
            ps.executeUpdate();
           }
          });
        } catch (Exception ex) {
            System.err.println("[SMS] audit log write failed: " + ex.getMessage());   // never block a login because of this
        }
    }

    static String env(String k, String d) {
        String v = System.getenv(k);
        return (v == null || v.isEmpty()) ? d : v;
    }

    // ---------- Hibernate helpers ----------

    /** Runs work that only reads, in its own Hibernate session. */
    public static <T> T read(Function<Session, T> work) {
        try (Session session = HibernateUtil.factory().openSession()) {
            return work.apply(session);
        }
    }

    /** Runs work that changes data, in ONE transaction. The audit triggers are told who is acting. */
    public static <T> T tx(Function<Session, T> work) {
        try (Session session = HibernateUtil.factory().openSession()) {
            Transaction t = session.beginTransaction();
            try {
                session.doWork(DB::applyActor);
                T result = work.apply(session);
                t.commit();
                return result;
            } catch (RuntimeException e) {
                try { t.rollback(); } catch (RuntimeException ignore) { }
                throw e;
            }
        }
    }

    /** Deletes one entity if it exists and the check passes. The database cascades to child rows. */
    public static <E> void delete(Class<E> type, int id, java.util.function.Predicate<E> allowed) {
        tx(session -> {
            E entity = session.get(type, id);
            if (entity != null && allowed.test(entity)) session.delete(entity);
            return null;
        });
    }

    /** HQL query written as "select new map(...)". Parameters are name, value, name, value ... */
    @SuppressWarnings("unchecked")
    public static List<Map<String, Object>> hql(int limit, String hql, Object... p) {
        return read(session -> {
            Query<?> q = session.createQuery(hql);
            for (int i = 0; i < p.length; i += 2) q.setParameter((String) p[i], p[i + 1]);
            if (limit > 0) q.setMaxResults(limit);
            return (List<Map<String, Object>>) (List<?>) q.getResultList();
        });
    }

    /** Native SQL (through the Hibernate session) for reports: joins, sub-queries, ILIKE, JSONB. */
    public static List<Map<String, Object>> query(String sql, Object... p) {
        return read(session -> session.doReturningWork(c -> {
            try (PreparedStatement ps = c.prepareStatement(sql)) {
                for (int i = 0; i < p.length; i++) ps.setObject(i + 1, p[i]);
                try (ResultSet rs = ps.executeQuery()) {
                    ResultSetMetaData md = rs.getMetaData();
                    List<Map<String, Object>> out = new ArrayList<>();
                    while (rs.next()) {
                        Map<String, Object> m = new LinkedHashMap<>();
                        for (int i = 1; i <= md.getColumnCount(); i++)
                            m.put(md.getColumnLabel(i).toLowerCase(), rs.getObject(i));
                        out.add(m);
                    }
                    return out;
                }
            }
        }));
    }

    public static Map<String, Object> one(String sql, Object... p) {
        List<Map<String, Object>> l = query(sql, p);
        return l.isEmpty() ? null : l.get(0);
    }

    // ---------- paginated + searchable user list (Students / Teachers tabs) ----------
    public static final int PAGE_SIZE = 20;

    /**
     * Loads ONE page of users of a role. Request params: page (1-based) and q (search in name or email).
     * Sets: userList, total, pageNo, pageCount, q.  Never loads the whole table into memory.
     */
    public static void loadUsers(HttpServletRequest req, String role) {
        String q = s(req, "q");
        if (q.length() > 60) q = q.substring(0, 60);
        String where = "role=?";
        List<Object> p = new ArrayList<>();
        p.add(role);
        if (!q.isEmpty()) {
            String like = "%" + q.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%";
            where += " AND (name ILIKE ? OR email ILIKE ?)";
            p.add(like);
            p.add(like);
        }
        long total = ((Number) one("SELECT count(*) c FROM users WHERE " + where, p.toArray()).get("c")).longValue();
        int pageCount = (int) Math.max(1, (total + PAGE_SIZE - 1) / PAGE_SIZE);
        int pageNo = Math.min(Math.max(num(req.getParameter("page")), 1), pageCount);
        List<Object> p2 = new ArrayList<>(p);
        p2.add(PAGE_SIZE);
        p2.add((pageNo - 1) * PAGE_SIZE);
        req.setAttribute("userList", query(
            "SELECT id,name,email,phone,course,semester,created_at FROM users WHERE " + where
          + " ORDER BY id DESC LIMIT ? OFFSET ?", p2.toArray()));
        req.setAttribute("total", total);
        req.setAttribute("pageNo", pageNo);
        req.setAttribute("pageCount", pageCount);
        req.setAttribute("q", q);
    }

    // ---------- helpers ----------
    public static int num(String s) {
        try { return Integer.parseInt(s.trim()); } catch (Exception e) { return 0; }
    }

    public static String s(HttpServletRequest r, String name) {
        String v = r.getParameter(name);
        return v == null ? "" : v.trim();
    }

    @SuppressWarnings("unchecked")
    public static Map<String, Object> user(HttpServletRequest r) {
        HttpSession s = r.getSession(false);
        return s == null ? null : (Map<String, Object>) s.getAttribute("user");
    }

    public static int uid(HttpServletRequest r) { return ((Number) user(r).get("id")).intValue(); }

    public static void flash(HttpServletRequest r, String m) { r.getSession().setAttribute("msg", m); }

    public static String hex(byte[] b) {
        StringBuilder sb = new StringBuilder();
        for (byte x : b) sb.append(String.format("%02x", x));
        return sb.toString();
    }

    public static String sha256(String s) {
        try { return hex(MessageDigest.getInstance("SHA-256").digest(s.getBytes(StandardCharsets.UTF_8))); }
        catch (Exception e) { throw new RuntimeException(e); }
    }

    /** Returns the ?tab= value if it is one of the allowed tabs, else the first allowed one (the default). */
    public static String tab(HttpServletRequest r, String... allowed) {
        String t = r.getParameter("tab");
        for (String a : allowed) if (a.equals(t)) return t;
        return allowed[0];
    }

    private static String nullIfEmpty(String v) { return v == null || v.isEmpty() ? null : v; }

    /** Creates a user (used by admin + teacher "add student/teacher" forms). Throws IllegalArgumentException with a friendly message. */
    public static void addUser(HttpServletRequest req, String role) {
        String name = s(req, "name"), email = s(req, "email").toLowerCase(), pw = s(req, "password"), phone = s(req, "phone");
        if (name.isEmpty() || email.isEmpty()) throw new IllegalArgumentException("Name and email are required");
        if (pw.length() < 6) throw new IllegalArgumentException("Password must be at least 6 characters");
        if (!phone.isEmpty() && !phone.matches("[0-9]{10}")) throw new IllegalArgumentException("Mobile number must be 10 digits");
        User u = new User();
        u.setName(name);
        u.setEmail(email);
        u.setPassword(sha256(pw));
        u.setRole(role);
        u.setPhone(nullIfEmpty(phone));
        u.setCourse(nullIfEmpty(s(req, "course")));
        u.setSemester(nullIfEmpty(s(req, "semester")));
        try {
            tx(session -> { session.persist(u); return null; });
        } catch (RuntimeException e) {
            for (Throwable t = e; t != null; t = t.getCause())
                if (t instanceof SQLException && "23505".equals(((SQLException) t).getSQLState()))
                    throw new IllegalArgumentException("This email is already registered");
            throw e;                                   // real DB problem: show it in the Tomcat log
        }
    }

    // ---------- Razorpay ----------
    /** Creates an order on Razorpay and returns the order id (order_xxx). */
    public static String createOrder(long paise, String receipt) throws IOException {
        HttpURLConnection h = (HttpURLConnection) new URL("https://api.razorpay.com/v1/orders").openConnection();
        h.setRequestMethod("POST");
        h.setDoOutput(true);
        String auth = Base64.getEncoder().encodeToString((RZP_KEY + ":" + RZP_SECRET).getBytes(StandardCharsets.UTF_8));
        h.setRequestProperty("Authorization", "Basic " + auth);
        h.setRequestProperty("Content-Type", "application/json");
        String body = "{\"amount\":" + paise + ",\"currency\":\"INR\",\"receipt\":\"" + receipt + "\"}";
        try (OutputStream o = h.getOutputStream()) { o.write(body.getBytes(StandardCharsets.UTF_8)); }
        InputStream is = h.getResponseCode() < 400 ? h.getInputStream() : h.getErrorStream();
        String res;
        try (Scanner sc = new Scanner(is, "UTF-8")) { res = sc.useDelimiter("\\A").hasNext() ? sc.next() : ""; }
        Matcher m = Pattern.compile("\"id\"\\s*:\\s*\"(order_[^\"]+)\"").matcher(res);
        if (m.find()) return m.group(1);
        throw new IOException("Razorpay error: " + res);
    }

    /** Verifies the payment signature: HMAC_SHA256(order_id|payment_id, secret). */
    public static boolean verify(String orderId, String payId, String sig) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(RZP_SECRET.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            String expected = hex(mac.doFinal((orderId + "|" + payId).getBytes(StandardCharsets.UTF_8)));
            return MessageDigest.isEqual(expected.getBytes(StandardCharsets.UTF_8), sig.getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) { return false; }
    }
}