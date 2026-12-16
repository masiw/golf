# Spec Delta

## ADDED Requirements

### Requirement: A hole is on one course
Each hole SHALL be on at most one course of the course list, and at most once on it. A hole on no course is a draft:
it is allowed, and the game does not play it. The test suite checks the course list against this rule.

#### Scenario: Shipped courses
- **WHEN** the course check runs on the game's data
- **THEN** no hole is on two courses, and none is twice on one course

#### Scenario: Hole on two courses
- **WHEN** a hole is on two courses of the course list
- **THEN** the course check fails and names the hole and both courses

#### Scenario: Hole twice on a course
- **WHEN** a hole is twice on one course
- **THEN** the course check fails and names the hole and the course

#### Scenario: Draft hole
- **WHEN** a hole file is on no course
- **THEN** the course check does not fail because of it
