# Frontend UI Decisions — Sterling RO Management

## 1. Visual Reference Inspection (Google Stitch MCP)
- **Project Name:** RO Service Management App (`projects/8501533024837612565`)
- **Design System Title:** *HydroMetric Field B2B*
- **Aesthetic Direction:** Professional, clinical-grade Indian Field Utility ERP.
- **Colors Adopted for Sterling RO Management:**
  - Primary: Deep Teal (`#00646F` / `#087F8C`) — Evoking pure water engineering.
  - Secondary: Crisp Aqua / Cyan (`#006A65` / `#36B8B0`).
  - Neutral Background: `#F8F9FB` / `#F6F8FA` — Glare-resistant off-white for outdoor field use.
  - Surface / Card: `#FFFFFF` pure white with subtle borders (`#E2E8F0`).
  - Dark Navy Text: `#172B3A` / `#191C1E` for ultra-high WCAG AAA contrast under bright sunlight.
  - Semantic Status Tones:
    - Success: `#10B981` (Completed, Paid, Healthy TDS)
    - Warning / Attention: `#F59E0B` (Service Due, Reschedule Required)
    - Error / Urgent: `#EF4444` (Cancelled, High TDS, Negative Stock Alert)
    - Info / Assigned: `#0284C7` (Assigned, In Progress)
- **Typography:** Clean geometric sans-serif (interchangeable with System / Roboto / Plus Jakarta Sans) with tabular numerals for Rupee amounts and TDS/pressure metrics.

## 2. Differences Between Stitch Reference and Backend Capabilities
1. **Application Branding:**
   - Stitch project title was "RO Service Management App"; the approved product name is **Sterling RO Management**.
2. **GST Invoicing:**
   - Some Stitch screens displayed detailed CGST/SGST/HSN fields.
   - Decision D-019 strictly scoped V1 to **Service Receipts** (sequential receipt numbers, optional flat tax in paise). Flutter UI generates clean, branded service receipts and receipts with integer paise conversion.
3. **Automated WhatsApp Reminders:**
   - Stitch mockups showed "Send via WhatsApp" buttons. Per D-008 (₹0 baseline), automated SMS/WhatsApp gateways are deferred. The Flutter app uses direct phone dialer intent (`tel:`) and deep link actions, without claiming automated WhatsApp delivery.
4. **Direct Stock Overwrite:**
   - Stitch UI had editable stock text fields; the backend forbids direct overwrites (D-017). The Flutter app routes all stock changes through the stock adjustment dialog with reason codes.
5. **Role Separation:**
   - Owner sees the complete administration shell (Reports, Staff, AMC, Billing, Inventory).
   - Technician sees their assigned route, job execution sheet, part consumption, and status transition controls.

