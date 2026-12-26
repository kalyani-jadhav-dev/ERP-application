package com.sms.model;

import javax.persistence.*;

/** Hibernate entity for the "questions" table. */
@Entity
@Table(name = "questions")
public class Question {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "quiz_id")
    private Quiz quiz;

    private String question;

    @Column(name = "opt_a")
    private String optA;

    @Column(name = "opt_b")
    private String optB;

    @Column(name = "opt_c")
    private String optC;

    @Column(name = "opt_d")
    private String optD;

    private String correct;

    public Integer getId() { return id; }
    public Quiz getQuiz() { return quiz; }
    public void setQuiz(Quiz quiz) { this.quiz = quiz; }
    public String getQuestion() { return question; }
    public void setQuestion(String question) { this.question = question; }
    public String getOptA() { return optA; }
    public void setOptA(String optA) { this.optA = optA; }
    public String getOptB() { return optB; }
    public void setOptB(String optB) { this.optB = optB; }
    public String getOptC() { return optC; }
    public void setOptC(String optC) { this.optC = optC; }
    public String getOptD() { return optD; }
    public void setOptD(String optD) { this.optD = optD; }
    public String getCorrect() { return correct; }
    public void setCorrect(String correct) { this.correct = correct; }
}
