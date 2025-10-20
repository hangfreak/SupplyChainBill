# SupplyChainBill Smart Contract

## Overview
A Clarity smart contract implementing an invoice protocol for supply chain participants with goods receipt verification and three-way matching functionality.

## Features

### 1. Purchase Order Management
- Create purchase orders with buyer, supplier, amount, and description
- Track PO status through the lifecycle (open → received → completed/under-review)
- Auto-incrementing PO IDs

### 2. Goods Receipt Verification
- Record goods receipt for purchase orders
- Verify that only the buyer can record receipt
- Track quantity received and notes
- Auto-verified receipts linked to POs

### 3. Invoice Submission
- Suppliers can submit invoices against purchase orders
- Track invoice amounts and descriptions
- Invoice status tracking (submitted → approved/review-required)

### 4. Three-Way Matching
- Automated matching of Purchase Order, Goods Receipt, and Invoice
- Validates:
  - All documents reference the same PO
  - Goods receipt is verified
  - Only buyer can perform matching
  - Prevents duplicate matching
- Automatic approval when PO amount = Invoice amount
- Manual review workflow for mismatched amounts

### 5. Payment Processing
- Manual payment approval for reviewed invoices
- Payment completion tracking
- Status transitions (pending-review → approved → paid)

## Public Functions

### `create-purchase-order`
Creates a new purchase order.
- **Parameters**: supplier (principal), amount (uint), description (string-ascii 256)
- **Returns**: PO ID
- **Authorization**: Any address (becomes the buyer)

### `record-goods-receipt`
Records receipt of goods for a purchase order.
- **Parameters**: po-id (uint), quantity-received (uint), notes (string-ascii 256)
- **Returns**: Goods Receipt ID
- **Authorization**: Buyer from the PO only

### `submit-invoice`
Submits an invoice for a purchase order.
- **Parameters**: po-id (uint), amount (uint), description (string-ascii 256)
- **Returns**: Invoice ID
- **Authorization**: Supplier from the PO only

### `perform-three-way-match`
Performs three-way matching between PO, GR, and Invoice.
- **Parameters**: po-id (uint), invoice-id (uint), gr-id (uint)
- **Returns**: Boolean (true if amounts match, false if review needed)
- **Authorization**: Buyer from the PO only

### `approve-payment`
Manually approves payment for invoices requiring review.
- **Parameters**: po-id (uint)
- **Returns**: Boolean
- **Authorization**: Buyer from the PO only

### `mark-payment-completed`
Marks a payment as completed.
- **Parameters**: po-id (uint)
- **Returns**: Boolean
- **Authorization**: Buyer from the PO only

## Read-Only Functions

- `get-purchase-order(po-id)` - Get PO details
- `get-goods-receipt(gr-id)` - Get GR details
- `get-invoice(invoice-id)` - Get invoice details
- `get-three-way-match(po-id)` - Get match record details
- `get-next-po-id()` - Get next PO ID
- `get-next-gr-id()` - Get next GR ID
- `get-next-invoice-id()` - Get next invoice ID

## Error Codes

- `u100`: Owner only operation
- `u101`: Record not found
- `u102`: Unauthorized access
- `u103`: Record already exists
- `u104`: Invalid status for operation
- `u105`: Amount mismatch
- `u106`: Already matched
- `u107`: Not ready for matching
- `u108`: Invalid amount (zero or negative)
- `u109`: Document reference mismatch
- `u110`: Goods receipt not verified

## Workflow Example

1. **Buyer** creates a purchase order → receives PO ID
2. **Buyer** receives goods and records receipt → receives GR ID
3. **Supplier** submits invoice → receives Invoice ID
4. **Buyer** performs three-way match:
   - If amounts match → Auto-approved
   - If amounts don't match → Requires manual review
5. **Buyer** (optional) manually approves payment if needed
6. **Buyer** marks payment as completed

## Status Transitions

### Purchase Order
- `open` → `received` → `completed` or `under-review`

### Invoice
- `submitted` → `approved` or `review-required`

### Payment
- `pending-review` → `approved` → `paid`

## Compilation Status
✅ Contract compiles successfully with Clarinet (Clarity version 3)

## Notes
- All amounts are in micro-units (uint)
- String descriptions limited to 256 ASCII characters
- Block heights tracked using `stacks-block-height`
- Principal-based authentication for all operations
