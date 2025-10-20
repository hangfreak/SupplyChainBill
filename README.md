# SupplyChainBill

SupplyChainBill is an invoice protocol for supply chain participants with goods receipt verification and three-way matching. Built on the Stacks blockchain using Clarity, this smart contract enables transparent and verifiable invoice processing through the automation of purchase orders, goods receipts, and invoice matching.

## Overview

SupplyChainBill implements a complete three-way matching system that validates purchase orders, goods receipts, and invoices before approving payments. This ensures that payments are only processed when all three documents align, reducing fraud, errors, and payment disputes in supply chain operations.

## Features

- **Purchase Order Management**: Create and track purchase orders with buyer, supplier, amount, and description details
- **Goods Receipt Recording**: Document receipt of goods with quantity verification and timestamping
- **Invoice Submission**: Suppliers can submit invoices linked to specific purchase orders
- **Three-Way Matching**: Automated matching of purchase orders, goods receipts, and invoices
- **Amount Verification**: Automatic validation that invoice amounts match purchase order amounts
- **Payment Approval Workflow**: Support for both automatic approval and manual review processes
- **Payment Status Tracking**: Track payment status from submission through completion
- **Role-Based Access Control**: Buyers and suppliers have distinct permissions and capabilities
- **Audit Trail**: All transactions are recorded on-chain with timestamps and principal addresses

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Data Structures

#### Purchase Orders
- `po-id`: Unique identifier
- `buyer`: Principal address of the buyer
- `supplier`: Principal address of the supplier
- `amount`: Purchase order amount
- `description`: Text description (max 256 characters)
- `created-at`: Block height at creation
- `status`: Current status (open, received, completed, under-review)

#### Goods Receipts
- `gr-id`: Unique identifier
- `po-id`: Associated purchase order ID
- `receiver`: Principal address of the receiver
- `quantity-received`: Quantity of goods received
- `received-at`: Block height at receipt
- `notes`: Additional notes (max 256 characters)
- `verified`: Verification status

#### Invoices
- `invoice-id`: Unique identifier
- `po-id`: Associated purchase order ID
- `supplier`: Principal address of the supplier
- `amount`: Invoice amount
- `invoice-date`: Block height at submission
- `description`: Text description (max 256 characters)
- `status`: Current status (submitted, approved, review-required)

#### Three-Way Matches
- `po-id`: Associated purchase order ID
- `invoice-id`: Associated invoice ID
- `gr-id`: Associated goods receipt ID
- `matched-by`: Principal address of the matcher
- `matched-at`: Block height at matching
- `approved`: Approval status
- `payment-status`: Current payment status (approved, pending-review, paid)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (version 14 or higher)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SupplyChainBill
```

2. Navigate to the contract directory:
```bash
cd SupplyChainBill_contract
```

3. Install dependencies (if using TypeScript tests):
```bash
npm install
```

4. Verify the contract setup:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Purchase Order

```clarity
;; Buyer creates a purchase order
(contract-call? .SupplyChainBill create-purchase-order
    'SP2SUPPLIER... ;; supplier principal
    u10000 ;; amount
    "Purchase of raw materials")
;; Returns: (ok u1) - PO ID 1
```

### Recording Goods Receipt

```clarity
;; Buyer records receipt of goods
(contract-call? .SupplyChainBill record-goods-receipt
    u1 ;; po-id
    u100 ;; quantity-received
    "Goods received in good condition")
;; Returns: (ok u1) - GR ID 1
```

### Submitting an Invoice

```clarity
;; Supplier submits an invoice
(contract-call? .SupplyChainBill submit-invoice
    u1 ;; po-id
    u10000 ;; amount
    "Invoice for raw materials")
;; Returns: (ok u1) - Invoice ID 1
```

### Performing Three-Way Match

```clarity
;; Buyer performs three-way matching
(contract-call? .SupplyChainBill perform-three-way-match
    u1 ;; po-id
    u1 ;; invoice-id
    u1) ;; gr-id
;; Returns: (ok true) if amounts match, automatically approves
;; Returns: (ok false) if amounts don't match, requires review
```

### Approving Payment (Manual Review)

```clarity
;; Buyer manually approves payment after review
(contract-call? .SupplyChainBill approve-payment u1) ;; po-id
;; Returns: (ok true)
```

### Marking Payment as Completed

```clarity
;; Buyer marks payment as completed
(contract-call? .SupplyChainBill mark-payment-completed u1) ;; po-id
;; Returns: (ok true)
```

### Reading Data

```clarity
;; Get purchase order details
(contract-call? .SupplyChainBill get-purchase-order u1)

;; Get goods receipt details
(contract-call? .SupplyChainBill get-goods-receipt u1)

;; Get invoice details
(contract-call? .SupplyChainBill get-invoice u1)

;; Get three-way match details
(contract-call? .SupplyChainBill get-three-way-match u1)
```

## Contract Functions Documentation

### Public Functions

#### `create-purchase-order`
Creates a new purchase order.

**Parameters:**
- `supplier` (principal): The supplier's principal address
- `amount` (uint): The purchase order amount (must be > 0)
- `description` (string-ascii 256): Description of the purchase

**Returns:** `(response uint uint)` - The new PO ID on success

**Authorization:** Any principal can create a PO as a buyer

#### `record-goods-receipt`
Records the receipt of goods for a purchase order.

**Parameters:**
- `po-id` (uint): The purchase order ID
- `quantity-received` (uint): The quantity of goods received
- `notes` (string-ascii 256): Notes about the receipt

**Returns:** `(response uint uint)` - The new GR ID on success

**Authorization:** Only the buyer from the PO can record receipt

**Validations:**
- PO must exist
- Caller must be the buyer
- PO status must be "open"

#### `submit-invoice`
Submits an invoice for a purchase order.

**Parameters:**
- `po-id` (uint): The purchase order ID
- `amount` (uint): The invoice amount (must be > 0)
- `description` (string-ascii 256): Description of the invoice

**Returns:** `(response uint uint)` - The new invoice ID on success

**Authorization:** Only the supplier from the PO can submit an invoice

**Validations:**
- PO must exist
- Caller must be the supplier
- Amount must be greater than 0

#### `perform-three-way-match`
Performs three-way matching between PO, goods receipt, and invoice.

**Parameters:**
- `po-id` (uint): The purchase order ID
- `invoice-id` (uint): The invoice ID
- `gr-id` (uint): The goods receipt ID

**Returns:** `(response bool uint)` - true if amounts match, false if review required

**Authorization:** Only the buyer from the PO can perform matching

**Validations:**
- All documents must exist
- Caller must be the buyer
- All documents must reference the same PO
- Goods receipt must be verified
- Invoice status must be "submitted"
- No existing match for the PO

**Behavior:**
- If PO amount equals invoice amount: automatically approves and sets status to "approved"
- If amounts don't match: sets status to "pending-review" for manual approval

#### `approve-payment`
Manually approves a payment after review.

**Parameters:**
- `po-id` (uint): The purchase order ID

**Returns:** `(response bool uint)` - true on success

**Authorization:** Only the buyer from the PO can approve payment

**Validations:**
- PO must exist
- Three-way match must exist
- Caller must be the buyer

#### `mark-payment-completed`
Marks a payment as completed.

**Parameters:**
- `po-id` (uint): The purchase order ID

**Returns:** `(response bool uint)` - true on success

**Authorization:** Only the buyer from the PO can mark payment as completed

**Validations:**
- PO must exist
- Three-way match must exist and be approved
- Caller must be the buyer

### Read-Only Functions

#### `get-purchase-order`
Retrieves purchase order details.

**Parameters:**
- `po-id` (uint): The purchase order ID

**Returns:** `(response (optional {...}) uint)` - PO details or none

#### `get-goods-receipt`
Retrieves goods receipt details.

**Parameters:**
- `gr-id` (uint): The goods receipt ID

**Returns:** `(response (optional {...}) uint)` - GR details or none

#### `get-invoice`
Retrieves invoice details.

**Parameters:**
- `invoice-id` (uint): The invoice ID

**Returns:** `(response (optional {...}) uint)` - Invoice details or none

#### `get-three-way-match`
Retrieves three-way match details.

**Parameters:**
- `po-id` (uint): The purchase order ID

**Returns:** `(response (optional {...}) uint)` - Match details or none

#### `get-next-po-id`
Returns the next purchase order ID.

**Returns:** `(response uint uint)` - Next PO ID

#### `get-next-gr-id`
Returns the next goods receipt ID.

**Returns:** `(response uint uint)` - Next GR ID

#### `get-next-invoice-id`
Returns the next invoice ID.

**Returns:** `(response uint uint)` - Next invoice ID

## Error Codes

- `u100` - `err-owner-only`: Operation restricted to contract owner
- `u101` - `err-not-found`: Requested resource not found
- `u102` - `err-unauthorized`: Caller not authorized for this operation
- `u103` - `err-already-exists`: Resource already exists
- `u104` - `err-invalid-status`: Invalid status for this operation
- `u105` - `err-amount-mismatch`: Amount mismatch detected
- `u106` - `err-already-matched`: Three-way match already exists for this PO
- `u107` - `err-not-ready-for-matching`: Not ready for matching
- `u108` - Amount must be greater than zero
- `u109` - Document reference mismatch (documents don't reference the same PO)
- `u110` - Goods receipt not verified

## Deployment Guide

### Local Development (Devnet)

1. Start the local environment:
```bash
clarinet integrate
```

2. Deploy the contract in the Clarinet console:
```clarity
::deploy .SupplyChainBill
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Alternatively, use the Stacks CLI:
```bash
stacks deploy SupplyChainBill_contract/contracts/SupplyChainBill.clar \
  --network testnet \
  --private-key <your-private-key>
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on the Stacks Explorer

## Workflow Example

A typical supply chain transaction flow:

1. **Buyer creates purchase order** - Buyer initiates a PO with supplier details and amount
2. **Supplier ships goods** - Supplier prepares and ships the ordered goods
3. **Buyer receives goods** - Buyer records goods receipt with verification
4. **Supplier submits invoice** - Supplier submits invoice for the delivered goods
5. **Buyer performs matching** - Buyer runs three-way match to validate all documents
6. **Automatic or manual approval** - System auto-approves if amounts match, otherwise requires review
7. **Payment completion** - Buyer marks payment as completed after transfer

## Security Notes

### Access Control
- **Purchase Order Creation**: Any principal can create a PO (becomes the buyer)
- **Goods Receipt**: Only the buyer from the PO can record receipt
- **Invoice Submission**: Only the supplier from the PO can submit invoices
- **Three-Way Matching**: Only the buyer can perform matching
- **Payment Approval**: Only the buyer can approve payments
- **Payment Completion**: Only the buyer can mark payments as completed

### Best Practices

1. **Amount Validation**: Always verify that amounts are greater than zero before creating POs or invoices

2. **Status Checks**: Ensure documents are in the correct status before operations:
   - PO must be "open" before recording goods receipt
   - Invoice must be "submitted" before three-way matching
   - Match must be "approved" before marking payment as completed

3. **Unique Matching**: Each PO can only have one three-way match. Ensure all details are correct before matching.

4. **Immutability**: Once created, document amounts and core details cannot be changed. Verify all information before submission.

5. **Off-Chain Coordination**: This contract handles the verification and approval workflow. Actual payment transfers should be coordinated off-chain or through separate payment contracts.

6. **Principal Verification**: Always verify that the correct principals are specified for buyers and suppliers, as these determine access control.

### Known Limitations

- String fields are limited to 256 ASCII characters
- No support for partial deliveries or split invoices
- One three-way match per purchase order
- No amendment functionality for submitted documents
- Block height is used for timestamps (not wall clock time)
- No built-in payment token transfer mechanism

### Audit Recommendations

Before production deployment, consider:
- Third-party security audit of the smart contract
- Comprehensive integration testing with real-world scenarios
- Load testing with multiple concurrent transactions
- Review of all error handling paths
- Documentation of operational procedures and incident response

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

Please refer to the LICENSE file in the repository for licensing information.

## Support

For issues, questions, or contributions, please open an issue on the project repository.

## Version History

- **1.0.0** - Initial release with core three-way matching functionality

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging the security and transparency of Bitcoin.
