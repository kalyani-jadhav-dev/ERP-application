package com.sms;

import javax.servlet.ServletContextEvent;
import javax.servlet.ServletContextListener;
import javax.servlet.annotation.WebListener;

/** Closes the HikariCP pool when Tomcat stops / redeploys the app (prevents leaked connections and threads). */
@WebListener
public class PoolShutdown implements ServletContextListener {
    @Override public void contextInitialized(ServletContextEvent e) { }
    @Override public void contextDestroyed(ServletContextEvent e) { DB.shutdown(); }
}
