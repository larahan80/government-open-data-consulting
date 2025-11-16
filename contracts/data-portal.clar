
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-OWNER (err u1001))
(define-constant ERR-NOT-FOUND (err u1002))
(define-constant ERR-INVALID-DATA (err u1003))
(define-constant ERR-PORTAL-EXISTS (err u1004))

(define-map data-inventories
  { inventory-id: uint }
  {
    agency-name: (string-ascii 64),
    dataset-count: uint,
    last-updated: uint,
    status: (string-ascii 16),
    creation-date: uint,
    active: bool
  }
)

(define-map datasets
  { dataset-id: uint }
  {
    inventory-id: uint,
    dataset-name: (string-ascii 64),
    description: (string-ascii 256),
    format: (string-ascii 16),
    record-count: uint,
    published-date: uint,
    update-frequency: (string-ascii 32)
  }
)

(define-map portal-instances
  { portal-id: uint }
  {
    portal-name: (string-ascii 64),
    agency-name: (string-ascii 64),
    datasets-published: uint,
    portal-url: (string-ascii 128),
    active: bool,
    created-at: uint
  }
)

(define-map community-engagements
  { engagement-id: uint }
  {
    portal-id: uint,
    engagement-type: (string-ascii 32),
    participant-count: uint,
    feedback-summary: (string-ascii 256),
    engagement-date: uint
  }
)

(define-data-var next-inventory-id uint u0)
(define-data-var next-dataset-id uint u0)
(define-data-var next-portal-id uint u0)
(define-data-var next-engagement-id uint u0)
(define-data-var total-public-datasets uint u0)
(define-data-var total-data-consumers uint u0)

(define-public (create-data-inventory (agency-name (string-ascii 64)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    
    (let ((inventory-id (var-get next-inventory-id)))
      (map-set data-inventories
        { inventory-id: inventory-id }
        {
          agency-name: agency-name,
          dataset-count: u0,
          last-updated: burn-block-height,
          status: "active     ",
          creation-date: burn-block-height,
          active: true
        }
      )
      (var-set next-inventory-id (+ inventory-id u1))
      (ok inventory-id)
    )
  )
)

(define-public (add-dataset (inventory-id uint) (name (string-ascii 64)) (description (string-ascii 256)) (format (string-ascii 16)) (records uint) (frequency (string-ascii 32)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    (asserts! (is-some (map-get? data-inventories { inventory-id: inventory-id })) ERR-NOT-FOUND)
    
    (let (
      (dataset-id (var-get next-dataset-id))
      (inventory (unwrap! (map-get? data-inventories { inventory-id: inventory-id }) ERR-NOT-FOUND))
    )
      (map-set datasets
        { dataset-id: dataset-id }
        {
          inventory-id: inventory-id,
          dataset-name: name,
          description: description,
          format: format,
          record-count: records,
          published-date: burn-block-height,
          update-frequency: frequency
        }
      )
      
      (map-set data-inventories
        { inventory-id: inventory-id }
        (merge inventory
          {
            dataset-count: (+ (get dataset-count inventory) u1),
            last-updated: burn-block-height
          }
        )
      )
      
      (var-set next-dataset-id (+ dataset-id u1))
      (var-set total-public-datasets (+ (var-get total-public-datasets) u1))
      (ok dataset-id)
    )
  )
)

(define-public (launch-data-portal (portal-name (string-ascii 64)) (agency-name (string-ascii 64)) (url (string-ascii 128)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    
    (let ((portal-id (var-get next-portal-id)))
      (map-set portal-instances
        { portal-id: portal-id }
        {
          portal-name: portal-name,
          agency-name: agency-name,
          datasets-published: u0,
          portal-url: url,
          active: true,
          created-at: burn-block-height
        }
      )
      (var-set next-portal-id (+ portal-id u1))
      (ok portal-id)
    )
  )
)

(define-public (record-community-engagement (portal-id uint) (engagement-type (string-ascii 32)) (participants uint) (feedback (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    (asserts! (is-some (map-get? portal-instances { portal-id: portal-id })) ERR-NOT-FOUND)
    
    (let ((engagement-id (var-get next-engagement-id)))
      (map-set community-engagements
        { engagement-id: engagement-id }
        {
          portal-id: portal-id,
          engagement-type: engagement-type,
          participant-count: participants,
          feedback-summary: feedback,
          engagement-date: burn-block-height
        }
      )
      (var-set next-engagement-id (+ engagement-id u1))
      (var-set total-data-consumers (+ (var-get total-data-consumers) participants))
      (ok engagement-id)
    )
  )
)

(define-read-only (get-inventory (inventory-id uint))
  (map-get? data-inventories { inventory-id: inventory-id })
)

(define-read-only (get-dataset (dataset-id uint))
  (map-get? datasets { dataset-id: dataset-id })
)

(define-read-only (get-portal (portal-id uint))
  (map-get? portal-instances { portal-id: portal-id })
)

(define-read-only (get-engagement (engagement-id uint))
  (map-get? community-engagements { engagement-id: engagement-id })
)

(define-read-only (get-total-datasets)
  (var-get total-public-datasets)
)

(define-read-only (get-total-consumers)
  (var-get total-data-consumers)
)

