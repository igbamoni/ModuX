;; ModuX Smart Contract
;; A decentralized educational content and learning path system for the Stacks blockchain

;; Constants
(define-constant platform-coordinator tx-sender)
(define-constant err-coordinator-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-course (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-course-exists (err u104))
(define-constant err-invalid-module (err u105))

;; Data Variables
(define-data-var next-course-id uint u1)
(define-data-var platform-active bool true)

;; Data Maps
(define-map courses 
  { course-id: uint }
  {
    instructor: principal,
    course-title: (string-ascii 64),
    syllabus: (string-ascii 256),
    launched-at: uint,
    is-published: bool,
    learner-count: uint
  }
)

(define-map course-modules
  { course-id: uint, module-number: uint }
  {
    content: (string-ascii 512),
    published-height: uint,
    content-checksum: (buff 32)
  }
)

(define-map course-learners
  { course-id: uint, learner: principal }
  { enrolled-at: uint, is-enrolled: bool }
)

(define-map instructor-courses
  { instructor: principal, course-id: uint }
  { launched-at: uint }
)

;; Private Functions
(define-private (is-platform-coordinator)
  (is-eq tx-sender platform-coordinator)
)

(define-private (is-course-instructor (course-id uint))
  (match (map-get? courses { course-id: course-id })
    course-info (is-eq tx-sender (get instructor course-info))
    false
  )
)

(define-private (course-exists (course-id uint))
  (is-some (map-get? courses { course-id: course-id }))
)

(define-private (generate-content-checksum (content (string-ascii 512)) (module-number uint))
  (sha256 (concat (unwrap-panic (to-consensus-buff? content)) 
                  (unwrap-panic (to-consensus-buff? module-number))))
)

;; Public Functions

;; Launch a new course
(define-public (launch-course (course-title (string-ascii 64)) (syllabus (string-ascii 256)))
  (let (
    (course-id (var-get next-course-id))
    (current-height burn-block-height)
  )
    (asserts! (var-get platform-active) err-unauthorized)
    (asserts! (> (len course-title) u0) err-invalid-course)
    
    (map-set courses 
      { course-id: course-id }
      {
        instructor: tx-sender,
        course-title: course-title,
        syllabus: syllabus,
        launched-at: current-height,
        is-published: true,
        learner-count: u0
      }
    )
    
    (map-set instructor-courses
      { instructor: tx-sender, course-id: course-id }
      { launched-at: current-height }
    )
    
    (var-set next-course-id (+ course-id u1))
    (ok course-id)
  )
)

;; Publish course module
(define-public (publish-module (course-id uint) (content (string-ascii 512)) (module-number uint))
  (let (
    (current-height burn-block-height)
    (content-checksum (generate-content-checksum content module-number))
  )
    (asserts! (var-get platform-active) err-unauthorized)
    (asserts! (course-exists course-id) err-not-found)
    (asserts! (is-course-instructor course-id) err-unauthorized)
    (asserts! (> module-number u0) err-invalid-module)
    (asserts! (> (len content) u0) err-invalid-course)
    
    (asserts! (is-some (map-get? courses { course-id: course-id })) err-not-found)
    (asserts! (get is-published (unwrap-panic (map-get? courses { course-id: course-id }))) err-unauthorized)
    
    (map-set course-modules
      { course-id: course-id, module-number: module-number }
      {
        content: content,
        published-height: burn-block-height,
        content-checksum: content-checksum
      }
    )
    
    (ok true)
  )
)

;; Enroll in course
(define-public (enroll-in-course (course-id uint))
  (let (
    (current-height burn-block-height)
  )
    (asserts! (var-get platform-active) err-unauthorized)
    (asserts! (course-exists course-id) err-not-found)
    (asserts! (is-none (map-get? course-learners { course-id: course-id, learner: tx-sender })) err-course-exists)
    
    (map-set course-learners
      { course-id: course-id, learner: tx-sender }
      { enrolled-at: current-height, is-enrolled: true }
    )
    
    (let (
      (course-info (unwrap! (map-get? courses { course-id: course-id }) err-not-found))
    )
      (map-set courses
        { course-id: course-id }
        (merge course-info { learner-count: (+ (get learner-count course-info) u1) }))
    )
    
    (ok true)
  )
)

;; Unenroll from course
(define-public (unenroll-from-course (course-id uint))
  (begin
    (asserts! (var-get platform-active) err-unauthorized)
    (asserts! (course-exists course-id) err-not-found)
    (asserts! (is-some (map-get? course-learners { course-id: course-id, learner: tx-sender })) err-not-found)
    
    (map-delete course-learners { course-id: course-id, learner: tx-sender })
    
    (let (
      (course-info (unwrap! (map-get? courses { course-id: course-id }) err-not-found))
    )
      (map-set courses
        { course-id: course-id }
        (merge course-info { learner-count: (- (get learner-count course-info) u1) }))
    )
    
    (ok true)
  )
)

;; Toggle course publication status (only instructor)
(define-public (toggle-course-status (course-id uint))
  (let (
    (course-info (unwrap! (map-get? courses { course-id: course-id }) err-not-found))
    (new-publication-status (not (get is-published course-info)))
  )
    (asserts! (var-get platform-active) err-unauthorized)
    (asserts! (course-exists course-id) err-not-found)
    (asserts! (is-course-instructor course-id) err-unauthorized)
    
    (map-set courses
      { course-id: course-id }
      (merge course-info { is-published: new-publication-status }))
    (ok new-publication-status)
  )
)

;; Coordinator function to toggle platform status
(define-public (toggle-platform-status)
  (begin
    (asserts! (is-platform-coordinator) err-coordinator-only)
    (var-set platform-active (not (var-get platform-active)))
    (ok (var-get platform-active))
  )
)

;; Read-only Functions

;; Get course information
(define-read-only (get-course-info (course-id uint))
  (map-get? courses { course-id: course-id })
)

;; Get course module content
(define-read-only (get-course-module (course-id uint) (module-number uint))
  (map-get? course-modules { course-id: course-id, module-number: module-number })
)

;; Check if user is enrolled
(define-read-only (is-enrolled (course-id uint) (learner principal))
  (match (map-get? course-learners { course-id: course-id, learner: learner })
    learner-info (get is-enrolled learner-info)
    false
  )
)

;; Get learner enrollment info
(define-read-only (get-enrollment-info (course-id uint) (learner principal))
  (map-get? course-learners { course-id: course-id, learner: learner })
)

;; Get current course ID counter
(define-read-only (get-next-course-id)
  (var-get next-course-id)
)

;; Get platform status
(define-read-only (get-platform-status)
  (var-get platform-active)
)

;; Get platform coordinator
(define-read-only (get-platform-coordinator)
  platform-coordinator
)

;; Check if caller is course instructor
(define-read-only (check-course-instructor (course-id uint) (caller principal))
  (match (map-get? courses { course-id: course-id })
    course-info (is-eq caller (get instructor course-info))
    false
  )
)