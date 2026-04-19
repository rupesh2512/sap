using { techvista.vendor as vendor } from '../db/schema';

/**
 * Vendor Portal Service
 * Provides self-service capabilities for vendors to:
 * - View purchase orders
 * - Submit invoices
 * - Track payment status
 */
service VendorPortalService @(requires: 'vendor-user') {

  /**
   * Purchase Orders issued to the vendor
   */
  @readonly
  entity PurchaseOrders as projection on vendor.PurchaseOrder {
    *,
    vendor.VendorName as VendorName,
    items : redirected to PurchaseOrderItems
  } where vendor.VendorNumber = $user.vendorId;

  /**
   * Purchase Order Items
   */
  @readonly
  entity PurchaseOrderItems as projection on vendor.PurchaseOrderItem {
    *,
    parent : redirected to PurchaseOrders
  };

  /**
   * Invoices submitted by vendor
   */
  entity Invoices as projection on vendor.VendorInvoice {
    *,
    vendor.VendorName as VendorName
  } where vendor.VendorNumber = $user.vendorId;

  /**
   * Payment status tracking
   */
  @readonly
  entity Payments as projection on vendor.Payment {
    *,
    vendor.VendorName as VendorName,
    invoice : redirected to Invoices
  } where vendor.VendorNumber = $user.vendorId;

  /**
   * Actions
   */
  
  /**
   * Submit invoice for a purchase order
   */
  action submitInvoice(
    poNumber: String,
    invoiceNumber: String,
    invoiceDate: Date,
    invoiceAmount: Decimal(15,2),
    currency: String(3),
    documentPDF: LargeBinary
  ) returns {
    invoiceId: UUID;
    status: String;
    message: String;
  };

  /**
   * Upload invoice PDF document
   */
  action uploadDocument(
    invoiceId: UUID,
    documentName: String,
    documentContent: LargeBinary
  ) returns {
    documentId: UUID;
    status: String;
  };

  /**
   * Request payment status for an invoice
   */
  function getPaymentStatus(invoiceNumber: String) returns {
    status: String;
    scheduledDate: Date;
    paidDate: Date;
    paidAmount: Decimal(15,2);
    paymentMethod: String;
    referenceNumber: String;
  };
}

/**
 * Implementation of VendorPortalService
 */
const cds = require('@sap/cds');

module.exports = cds.service.impl(async function() {
  
  const { PurchaseOrders, Invoices, Payments } = this.entities;
  const S4HANAService = await cds.connect.to('S4HANA');

  /**
   * Read POs from S/4HANA MM module
   */
  this.on('READ', 'PurchaseOrders', async (req) => {
    const vendorId = req.user.attr.vendorId;
    
    // Call S/4HANA OData service
    const poData = await S4HANAService.run(
      SELECT.from('A_PurchaseOrder')
        .where({ Supplier: vendorId })
        .columns([
          'PurchaseOrder',
          'PurchaseOrderDate',
          'Supplier',
          'CompanyCode',
          'PurchaseOrderType',
          'DocumentCurrency',
          'NetAmount',
          'GrossAmount',
          'PaymentTerms',
          'IncotermsLocation',
          'to_Item'
        ])
    );

    return poData;
  });

  /**
   * Submit invoice action
   */
  this.on('submitInvoice', async (req) => {
    const {
      poNumber,
      invoiceNumber,
      invoiceDate,
      invoiceAmount,
      currency,
      documentPDF
    } = req.data;

    const vendorId = req.user.attr.vendorId;

    try {
      // 1. Validate PO exists and belongs to vendor
      const po = await S4HANAService.run(
        SELECT.one.from('A_PurchaseOrder')
          .where({
            PurchaseOrder: poNumber,
            Supplier: vendorId
          })
      );

      if (!po) {
        return {
          status: 'ERROR',
          message: 'Purchase Order not found or does not belong to your account'
        };
      }

      // 2. Store invoice in BTP database
      const invoice = await INSERT.into(Invoices).entries({
        InvoiceNumber: invoiceNumber,
        InvoiceDate: invoiceDate,
        PurchaseOrderNumber: poNumber,
        VendorNumber: vendorId,
        InvoiceAmount: invoiceAmount,
        Currency: currency,
        Status: 'SUBMITTED',
        SubmissionDate: new Date()
      });

      // 3. Upload PDF to Document Management Service
      const docService = await cds.connect.to('DocumentManagementService');
      const documentId = await docService.uploadDocument({
        fileName: `Invoice_${invoiceNumber}.pdf`,
        mimeType: 'application/pdf',
        content: documentPDF,
        metadata: {
          invoiceNumber: invoiceNumber,
          poNumber: poNumber,
          vendorId: vendorId
        }
      });

      // 4. Trigger workflow in S/4HANA for invoice verification
      await this._triggerInvoiceWorkflow(invoiceNumber, poNumber, documentId);

      // 5. Send notification
      await this._sendNotification(vendorId, 'INVOICE_SUBMITTED', {
        invoiceNumber: invoiceNumber,
        poNumber: poNumber
      });

      return {
        invoiceId: invoice.ID,
        status: 'SUCCESS',
        message: `Invoice ${invoiceNumber} submitted successfully and is pending verification`
      };

    } catch (error) {
      console.error('Error submitting invoice:', error);
      return {
        status: 'ERROR',
        message: error.message
      };
    }
  });

  /**
   * Trigger invoice verification workflow in S/4HANA
   */
  this._triggerInvoiceWorkflow = async function(invoiceNumber, poNumber, documentId) {
    // Call SAP Build Process Automation API
    const workflowService = await cds.connect.to('WorkflowManagement');
    
    await workflowService.startInstance({
      definitionId: 'invoice_verification',
      context: {
        invoiceNumber: invoiceNumber,
        purchaseOrder: poNumber,
        documentId: documentId,
        verificationType: 'three_way_match'
      }
    });
  };

  /**
   * Send notification to vendor
   */
  this._sendNotification = async function(vendorId, eventType, data) {
    const notificationService = await cds.connect.to('NotificationService');
    
    // Get vendor email
    const vendor = await SELECT.one.from('vendor.Vendor')
      .where({ VendorNumber: vendorId })
      .columns('Email');

    await notificationService.send({
      recipient: vendor.Email,
      template: eventType,
      data: data
    });
  };

  /**
   * Get payment status
   */
  this.on('getPaymentStatus', async (req) => {
    const { invoiceNumber } = req.data;
    const vendorId = req.user.attr.vendorId;

    // Query S/4HANA for payment information
    const payment = await S4HANAService.run(
      SELECT.one.from('A_OperationalAcctgDocItem')
        .where({
          ReferenceDocument: invoiceNumber,
          Supplier: vendorId
        })
        .columns([
          'AccountingDocument',
          'ClearingDate',
          'AmountInCompanyCodeCurrency',
          'PaymentMethod',
          'PaymentReference'
        ])
    );

    if (!payment) {
      return {
        status: 'NOT_FOUND',
        message: 'Payment information not available'
      };
    }

    return {
      status: payment.ClearingDate ? 'PAID' : 'PENDING',
      scheduledDate: payment.ScheduledPaymentDate,
      paidDate: payment.ClearingDate,
      paidAmount: payment.AmountInCompanyCodeCurrency,
      paymentMethod: payment.PaymentMethod,
      referenceNumber: payment.PaymentReference
    };
  });

  /**
   * After invoice update, sync with S/4HANA
   */
  this.after('UPDATE', 'Invoices', async (data, req) => {
    if (data.Status === 'VERIFIED') {
      // Post invoice to S/4HANA FI module
      await this._postInvoiceToS4HANA(data);
    }
  });

  /**
   * Post verified invoice to S/4HANA
   */
  this._postInvoiceToS4HANA = async function(invoice) {
    // Create invoice in S/4HANA MM (MIRO)
    const invoicePayload = {
      InvoiceDocument: invoice.InvoiceNumber,
      FiscalYear: new Date().getFullYear(),
      CompanyCode: 'TV01',
      DocumentDate: invoice.InvoiceDate,
      PostingDate: new Date(),
      InvoicingParty: invoice.VendorNumber,
      DocumentCurrency: invoice.Currency,
      InvoiceGrossAmount: invoice.InvoiceAmount,
      PurchaseOrderReference: invoice.PurchaseOrderNumber,
      DocumentHeaderText: `Vendor Portal Invoice ${invoice.InvoiceNumber}`,
      to_Item: invoice.Items.map(item => ({
        PurchaseOrder: invoice.PurchaseOrderNumber,
        PurchaseOrderItem: item.POItemNumber,
        QuantityInPurchaseOrderUnit: item.Quantity,
        TaxCode: 'I1',
        DocumentCurrency: invoice.Currency
      }))
    };

    await S4HANAService.run(
      INSERT.into('A_SupplierInvoice').entries(invoicePayload)
    );
  };

  /**
   * Read payments with enriched data
   */
  this.after('READ', 'Payments', async (payments) => {
    if (!Array.isArray(payments)) payments = [payments];

    for (let payment of payments) {
      // Enrich with real-time data from S/4HANA
      const s4Payment = await this.getPaymentStatus({
        data: { invoiceNumber: payment.InvoiceNumber }
      });
      
      Object.assign(payment, s4Payment);
    }

    return payments;
  });

  /**
   * Dashboard data for vendor
   */
  this.on('getDashboardData', async (req) => {
    const vendorId = req.user.attr.vendorId;

    const [pos, invoices, payments] = await Promise.all([
      SELECT.from(PurchaseOrders).where({ VendorNumber: vendorId }),
      SELECT.from(Invoices).where({ VendorNumber: vendorId }),
      SELECT.from(Payments).where({ VendorNumber: vendorId })
    ]);

    return {
      openPOs: pos.filter(po => po.Status === 'OPEN').length,
      totalPOValue: pos.reduce((sum, po) => sum + po.NetAmount, 0),
      pendingInvoices: invoices.filter(inv => inv.Status === 'SUBMITTED').length,
      overduePayments: payments.filter(pay => 
        pay.Status === 'OVERDUE' || 
        (pay.ScheduledDate < new Date() && !pay.PaidDate)
      ).length,
      paidThisMonth: payments.filter(pay => {
        const paidDate = new Date(pay.PaidDate);
        const now = new Date();
        return paidDate.getMonth() === now.getMonth() && 
               paidDate.getFullYear() === now.getFullYear();
      }).reduce((sum, pay) => sum + pay.PaidAmount, 0)
    };
  });

});
