package com.sms;

import com.sms.model.*;
import org.hibernate.SessionFactory;
import org.hibernate.cfg.Configuration;

/** Builds ONE SessionFactory for the whole application. Connections come from the HikariCP pool. */
public final class HibernateUtil {

    private static final SessionFactory FACTORY = build();

    private HibernateUtil() { }

    private static SessionFactory build() {
        int size = DB.num(DB.env("DB_POOL_SIZE", "10"));
        if (size <= 0) size = 10;

        Configuration cfg = new Configuration();
        cfg.setProperty("hibernate.connection.driver_class", "org.postgresql.Driver");
        cfg.setProperty("hibernate.connection.url", DB.URL);
        cfg.setProperty("hibernate.connection.username", DB.USER);
        cfg.setProperty("hibernate.connection.password", DB.PASS);
        cfg.setProperty("hibernate.connection.autocommit", "true");   // Hibernate turns it off inside transactions
        cfg.setProperty("hibernate.dialect", "org.hibernate.dialect.PostgreSQL10Dialect");
        cfg.setProperty("hibernate.hbm2ddl.auto", "none");            // tables are created by sql/schema.sql

        // connection pool (HikariCP)
        cfg.setProperty("hibernate.connection.provider_class", "org.hibernate.hikaricp.internal.HikariCPConnectionProvider");
        cfg.setProperty("hibernate.hikari.maximumPoolSize", String.valueOf(size));
        cfg.setProperty("hibernate.hikari.minimumIdle", String.valueOf(Math.min(2, size)));
        cfg.setProperty("hibernate.hikari.connectionTimeout", "10000");

        for (Class<?> c : new Class<?>[]{User.class, Subject.class, Attendance.class, Quiz.class,
                Question.class, Result.class, Exam.class, ExamForm.class})
            cfg.addAnnotatedClass(c);

        return cfg.buildSessionFactory();
    }

    public static SessionFactory factory() { return FACTORY; }

    public static void shutdown() { FACTORY.close(); }
}
