# ModuX Smart Contract

A decentralized educational content and learning path system built on the Stacks blockchain using Clarity smart contracts.

## Overview

ModuX is a blockchain-based educational platform that enables instructors to create and publish courses while learners can enroll and access educational content. All course data, enrollments, and module content are stored immutably on the blockchain, ensuring transparency and permanence of educational records.

## Features

- **Course Creation**: Instructors can launch courses with titles and syllabi
- **Module Publishing**: Course content can be organized into modules with cryptographic checksums
- **Enrollment Management**: Learners can enroll in and unenroll from courses
- **Access Control**: Role-based permissions for instructors and platform coordinators
- **Course Visibility**: Instructors can toggle course publication status
- **Platform Governance**: Coordinator can activate/deactivate the entire platform

## Smart Contract Architecture

### Data Structures

#### Courses Map
Stores core course information:
- `instructor`: Course creator's principal address
- `course-title`: Course name (max 64 characters)
- `syllabus`: Course description (max 256 characters)
- `launched-at`: Block height when course was created
- `is-published`: Visibility status
- `learner-count`: Total enrolled learners

#### Course Modules Map
Stores individual module content:
- `content`: Module text content (max 512 characters)
- `published-height`: Block height when published
- `content-checksum`: SHA-256 hash for content verification

#### Course Learners Map
Tracks enrollment status:
- `enrolled-at`: Block height of enrollment
- `is-enrolled`: Current enrollment status

#### Instructor Courses Map
Links instructors to their courses with launch timestamps

### Constants

- `platform-coordinator`: Contract deployer address
- Error codes:
  - `err-coordinator-only (u100)`: Only platform coordinator allowed
  - `err-not-found (u101)`: Resource doesn't exist
  - `err-invalid-course (u102)`: Invalid course data
  - `err-unauthorized (u103)`: Permission denied
  - `err-course-exists (u104)`: Already enrolled
  - `err-invalid-module (u105)`: Invalid module data

## Public Functions

### `launch-course`
```clarity
(launch-course (course-title (string-ascii 64)) (syllabus (string-ascii 256)))
```
Creates a new course and assigns the caller as instructor.

**Requirements:**
- Platform must be active
- Course title must not be empty
- Returns course ID on success

### `publish-module`
```clarity
(publish-module (course-id uint) (content (string-ascii 512)) (module-number uint))
```
Publishes a module to an existing course.

**Requirements:**
- Platform must be active
- Course must exist and be published
- Caller must be the course instructor
- Module number must be greater than 0
- Content must not be empty

### `enroll-in-course`
```clarity
(enroll-in-course (course-id uint))
```
Enrolls the caller in a course.

**Requirements:**
- Platform must be active
- Course must exist
- Caller must not already be enrolled

### `unenroll-from-course`
```clarity
(unenroll-from-course (course-id uint))
```
Removes the caller's enrollment from a course.

**Requirements:**
- Platform must be active
- Course must exist
- Caller must be enrolled

### `toggle-course-status`
```clarity
(toggle-course-status (course-id uint))
```
Toggles course visibility between published and unpublished.

**Requirements:**
- Platform must be active
- Course must exist
- Caller must be the course instructor

### `toggle-platform-status`
```clarity
(toggle-platform-status)
```
Activates or deactivates the entire platform.

**Requirements:**
- Caller must be the platform coordinator

## Read-Only Functions

### `get-course-info`
Returns all information about a specific course.

### `get-course-module`
Retrieves module content and metadata for a specific course module.

### `is-enrolled`
Checks if a learner is enrolled in a course.

### `get-enrollment-info`
Returns detailed enrollment information for a learner in a course.

### `get-next-course-id`
Returns the ID that will be assigned to the next course.

### `get-platform-status`
Returns whether the platform is currently active.

### `get-platform-coordinator`
Returns the principal address of the platform coordinator.

### `check-course-instructor`
Verifies if a given principal is the instructor of a course.

## Security Features

1. **Content Integrity**: SHA-256 checksums ensure module content hasn't been tampered with
2. **Access Control**: Multi-level permissions (coordinator, instructor, learner)
3. **Immutable Records**: All enrollments and course data stored permanently on-chain
4. **Platform Kill Switch**: Coordinator can disable platform in emergencies

## Usage Example

### Deploying and Launching a Course

```clarity
;; 1. Launch a new course
(contract-call? .knowledgehub launch-course 
  "Introduction to Blockchain" 
  "Learn the fundamentals of blockchain technology and cryptocurrency")
;; Returns: (ok u1) - Course ID 1

;; 2. Publish first module
(contract-call? .knowledgehub publish-module 
  u1 
  "Module 1: What is blockchain? A distributed ledger technology..." 
  u1)
;; Returns: (ok true)

;; 3. Student enrolls
(contract-call? .knowledgehub enroll-in-course u1)
;; Returns: (ok true)
```

### Querying Course Data

```clarity
;; Get course information
(contract-call? .knowledgehub get-course-info u1)

;; Get module content
(contract-call? .knowledgehub get-course-module u1 u1)

;; Check enrollment status
(contract-call? .knowledgehub is-enrolled u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Limitations

- Course titles limited to 64 ASCII characters
- Syllabi limited to 256 ASCII characters
- Module content limited to 512 ASCII characters
- No course modification after creation (immutable by design)
- No student progress tracking within modules
- No certification or completion tracking

## Future Enhancements

Potential improvements for future versions:

1. **Completion Tracking**: Record student progress through modules
2. **Certifications**: Issue NFT certificates upon course completion
3. **Reviews and Ratings**: Allow students to rate courses
4. **Course Updates**: Enable instructors to update course information
5. **Prerequisites**: Require completion of certain courses before enrollment
6. **Payment Integration**: Add tuition fees using STX or SIP-010 tokens
7. **Extended Content**: Support for external content links (IPFS, Arweave)
8. **Quizzes and Assessments**: On-chain quiz functionality

## Development

### Prerequisites
- Clarinet CLI
- Stacks blockchain node (testnet/mainnet)

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy