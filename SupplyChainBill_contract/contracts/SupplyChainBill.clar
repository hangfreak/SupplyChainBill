;; title: SupplyChainBill
;; version: 1.0.0
;; summary: Invoice protocol for supply chain participants with goods receipt verification and three-way matching
;; description: This contract enables supply chain participants to create purchase orders, record goods receipts,
;; submit invoices, and perform three-way matching to verify and approve payments.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-amount-mismatch (err u105))
(define-constant err-already-matched (err u106))
(define-constant err-not-ready-for-matching (err u107))

;; Data Variables
(define-data-var next-po-id uint u1)
(define-data-var next-gr-id uint u1)
(define-data-var next-invoice-id uint u1)

;; Data Maps
;; Purchase Orders
(define-map purchase-orders
    { po-id: uint }
    {
        buyer: principal,
        supplier: principal,
        amount: uint,
        description: (string-ascii 256),
        created-at: uint,
        status: (string-ascii 20)
    }
)

;; Goods Receipts
(define-map goods-receipts
    { gr-id: uint }
    {
        po-id: uint,
        receiver: principal,
        quantity-received: uint,
        received-at: uint,
        notes: (string-ascii 256),
        verified: bool
    }
)

;; Invoices
(define-map invoices
    { invoice-id: uint }
    {
        po-id: uint,
        supplier: principal,
        amount: uint,
        invoice-date: uint,
        description: (string-ascii 256),
        status: (string-ascii 20)
    }
)

;; Three-Way Match Records
(define-map three-way-matches
    { po-id: uint }
    {
        invoice-id: uint,
        gr-id: uint,
        matched-by: principal,
        matched-at: uint,
        approved: bool,
        payment-status: (string-ascii 20)
    }
)

;; Public Functions

;; Create a new purchase order
(define-public (create-purchase-order (supplier principal) (amount uint) (description (string-ascii 256)))
    (let
        (
            (po-id (var-get next-po-id))
        )
        (asserts! (> amount u0) (err u108))
        (map-set purchase-orders
            { po-id: po-id }
            {
                buyer: tx-sender,
                supplier: supplier,
                amount: amount,
                description: description,
                created-at: stacks-block-height,
                status: "open"
            }
        )
        (var-set next-po-id (+ po-id u1))
        (ok po-id)
    )
)

;; Record goods receipt
(define-public (record-goods-receipt (po-id uint) (quantity-received uint) (notes (string-ascii 256)))
    (let
        (
            (po (unwrap! (map-get? purchase-orders { po-id: po-id }) err-not-found))
            (gr-id (var-get next-gr-id))
        )
        ;; Verify the receiver is the buyer from the PO
        (asserts! (is-eq tx-sender (get buyer po)) err-unauthorized)
        (asserts! (is-eq (get status po) "open") err-invalid-status)

        (map-set goods-receipts
            { gr-id: gr-id }
            {
                po-id: po-id,
                receiver: tx-sender,
                quantity-received: quantity-received,
                received-at: stacks-block-height,
                notes: notes,
                verified: true
            }
        )

        ;; Update PO status
        (map-set purchase-orders
            { po-id: po-id }
            (merge po { status: "received" })
        )

        (var-set next-gr-id (+ gr-id u1))
        (ok gr-id)
    )
)

;; Submit invoice
(define-public (submit-invoice (po-id uint) (amount uint) (description (string-ascii 256)))
    (let
        (
            (po (unwrap! (map-get? purchase-orders { po-id: po-id }) err-not-found))
            (invoice-id (var-get next-invoice-id))
        )
        ;; Verify the sender is the supplier from the PO
        (asserts! (is-eq tx-sender (get supplier po)) err-unauthorized)
        (asserts! (> amount u0) (err u108))

        (map-set invoices
            { invoice-id: invoice-id }
            {
                po-id: po-id,
                supplier: tx-sender,
                amount: amount,
                invoice-date: stacks-block-height,
                description: description,
                status: "submitted"
            }
        )

        (var-set next-invoice-id (+ invoice-id u1))
        (ok invoice-id)
    )
)

;; Perform three-way matching
(define-public (perform-three-way-match (po-id uint) (invoice-id uint) (gr-id uint))
    (let
        (
            (po (unwrap! (map-get? purchase-orders { po-id: po-id }) err-not-found))
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) err-not-found))
            (gr (unwrap! (map-get? goods-receipts { gr-id: gr-id }) err-not-found))
        )
        ;; Verify the matcher is the buyer
        (asserts! (is-eq tx-sender (get buyer po)) err-unauthorized)

        ;; Verify all documents reference the same PO
        (asserts! (is-eq (get po-id invoice) po-id) (err u109))
        (asserts! (is-eq (get po-id gr) po-id) (err u109))

        ;; Verify goods receipt is verified
        (asserts! (get verified gr) (err u110))

        ;; Verify invoice status is submitted
        (asserts! (is-eq (get status invoice) "submitted") err-invalid-status)

        ;; Check if already matched
        (asserts! (is-none (map-get? three-way-matches { po-id: po-id })) err-already-matched)

        ;; Verify amount matching (PO amount = invoice amount)
        (let
            (
                (amounts-match (is-eq (get amount po) (get amount invoice)))
            )

            ;; Create three-way match record
            (map-set three-way-matches
                { po-id: po-id }
                {
                    invoice-id: invoice-id,
                    gr-id: gr-id,
                    matched-by: tx-sender,
                    matched-at: stacks-block-height,
                    approved: amounts-match,
                    payment-status: (if amounts-match "approved" "pending-review")
                }
            )

            ;; Update invoice status
            (map-set invoices
                { invoice-id: invoice-id }
                (merge invoice { status: (if amounts-match "approved" "review-required") })
            )

            ;; Update PO status
            (map-set purchase-orders
                { po-id: po-id }
                (merge po { status: (if amounts-match "completed" "under-review") })
            )

            (ok amounts-match)
        )
    )
)

;; Approve payment (for cases requiring manual review)
(define-public (approve-payment (po-id uint))
    (let
        (
            (po (unwrap! (map-get? purchase-orders { po-id: po-id }) err-not-found))
            (match-record (unwrap! (map-get? three-way-matches { po-id: po-id }) err-not-found))
            (invoice (unwrap! (map-get? invoices { invoice-id: (get invoice-id match-record) }) err-not-found))
        )
        ;; Verify the approver is the buyer
        (asserts! (is-eq tx-sender (get buyer po)) err-unauthorized)

        ;; Update match record
        (map-set three-way-matches
            { po-id: po-id }
            (merge match-record { approved: true, payment-status: "approved" })
        )

        ;; Update invoice status
        (map-set invoices
            { invoice-id: (get invoice-id match-record) }
            (merge invoice { status: "approved" })
        )

        ;; Update PO status
        (map-set purchase-orders
            { po-id: po-id }
            (merge po { status: "completed" })
        )

        (ok true)
    )
)

;; Mark payment as completed
(define-public (mark-payment-completed (po-id uint))
    (let
        (
            (po (unwrap! (map-get? purchase-orders { po-id: po-id }) err-not-found))
            (match-record (unwrap! (map-get? three-way-matches { po-id: po-id }) err-not-found))
        )
        ;; Verify the sender is the buyer
        (asserts! (is-eq tx-sender (get buyer po)) err-unauthorized)
        (asserts! (get approved match-record) err-invalid-status)

        ;; Update match record
        (map-set three-way-matches
            { po-id: po-id }
            (merge match-record { payment-status: "paid" })
        )

        (ok true)
    )
)

;; Read-only functions

;; Get purchase order details
(define-read-only (get-purchase-order (po-id uint))
    (ok (map-get? purchase-orders { po-id: po-id }))
)

;; Get goods receipt details
(define-read-only (get-goods-receipt (gr-id uint))
    (ok (map-get? goods-receipts { gr-id: gr-id }))
)

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
    (ok (map-get? invoices { invoice-id: invoice-id }))
)

;; Get three-way match details
(define-read-only (get-three-way-match (po-id uint))
    (ok (map-get? three-way-matches { po-id: po-id }))
)

;; Get next IDs for reference
(define-read-only (get-next-po-id)
    (ok (var-get next-po-id))
)

(define-read-only (get-next-gr-id)
    (ok (var-get next-gr-id))
)

(define-read-only (get-next-invoice-id)
    (ok (var-get next-invoice-id))
)
