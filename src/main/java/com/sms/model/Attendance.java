package com.sms.model;

import javax.persistence.*;
import java.sql.Date;

/** Hibernate entity for the "attendance" table. */
@Entity
@Table(name = "attendance")
public class Attendance {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "subject_id")
    private Subject subject;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "student_id")
    private User student;

    @Column(name = "att_date")
    private Date attDate;

    private String status;

    public Integer getId() { return id; }
    public Subject getSubject() { return subject; }
    public void setSubject(Subject subject) { this.subject = subject; }
    public User getStudent() { return student; }
    public void setStudent(User student) { this.student = student; }
    public Date getAttDate() { return attDate; }
    public void setAttDate(Date attDate) { this.attDate = attDate; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
}
