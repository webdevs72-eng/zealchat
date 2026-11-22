
# Merchant Role Flow

**Version:** 1.0.0  
**Status:** Active  
**Last Updated:** 22 July 2026

---

## Overview
A Merchant is a user who has applied and been approved to sell products on ZealChat. Merchants have access to all Customer features plus a dedicated Merchant Dashboard and store management tools.

---

## Merchant Onboarding Flow

1. **Customer Account**
   - First, create a regular Customer account
   - Complete profile setup

2. **Merchant Application**
   - Navigate to "Become a Merchant"
   - Fill out application form:
     - Business name
     - Business description
     - Business email
     - Business phone number
     - Business address
     - Select category
     - Upload verification documents
   - Submit application

3. **Application Review**
   - Application status becomes "Pending Verification" → "Under Review"
   - Admin reviews application
   - If approved: Merchant account activated, `profiles.is_merchant` set to `true`
   - If rejected: Application status becomes "Rejected"; user may reapply

---

## Merchant Lifecycle Stages
- **Draft**: Application started but not submitted
- **Pending Verification**: Application submitted, waiting for admin review
- **Under Review**: Admin actively reviewing application
- **Approved**: Merchant account active, store visible to customers
- **Suspended**: Merchant account temporarily disabled (admin action)
- **Rejected**: Application denied
- **Archived**: Merchant account permanently disabled

---

## Merchant Feature Flows

### 1. Merchant Dashboard
- **Overview**: View key metrics (sales, orders, revenue, etc.)
- **Quick Actions**: Manage products, orders, store settings

### 2. Store Management
- **Business Info**: Edit business name, description, email, phone, address
- **Branding**: Upload business logo and banner
- **Category**: Update merchant category
- **Operating Hours**: Set store opening/closing hours
- **Vacation Mode**: Enable/disable vacation mode and set vacation message
- **Delivery Locations**: Configure delivery areas and fees

### 3. Product Management
- **Add Products**:
  - Product name
  - Slug (unique per merchant)
  - Description
  - Price (₦)
  - Stock quantity (0 for digital products)
  - Product type (physical/digital)
  - Category
  - Images
  - Tags
  - Mark as featured (if eligible)
- **Edit Products**: Update existing product details
- **Delete Products**: Remove products from store
- **Inventory**: Track stock levels for physical products

### 4. Order Management
- **View Orders**: See all orders, filter by status
- **Order Actions**:
  - Accept order
  - Mark as preparing
  - Mark as shipped (add tracking number)
  - Mark as delivered
  - Cancel order
  - Process refund
- **Communicate**: Message customers about their orders
- **Order Status History**: View full audit trail of order status changes

### 5. Coupons
- **Create Coupons**: Generate marketplace coupons for customers
- **Manage Coupons**: Edit, delete, or deactivate coupons

### 6. Withdrawals
- **Request Withdrawal**:
  - Enter withdrawal amount
  - Enter bank details (bank name, account name, account number)
  - Submit request
- **View Withdrawal History**: Check status of past withdrawals

### 7. Analytics
- **Sales Analytics**: View sales reports, revenue trends
- **Product Analytics**: See best-selling products
- **Customer Insights**: Understand customer behavior

### 8. Customer Messaging
- **Chat with Customers**: Message customers directly about orders or inquiries
- **Receive Messages**: Get messages from customers

---

## Merchant Wallet & Balance
- **Customer Wallet**: Regular wallet for personal use (fund, spend, etc.)
- **Merchant Balance**: Separate balance for store earnings
  - Completed orders credit merchant balance
  - Rejected orders trigger refunds to customers
  - Withdrawals debit merchant balance after admin approval

---

## Permissions
- Can access Merchant Dashboard
- Can manage store settings
- Can add/edit/delete products
- Can manage inventory
- Can view and manage orders
- Can create and manage coupons
- Can request withdrawals
- Can view analytics
- Can message customers
- Retains all Customer permissions

---

## Notes
- Merchants remain regular Customers and can use all customer features.
- Only approved merchants are visible in the marketplace.
- Withdrawals require platform validation before processing.
