using VendorPortalService from './VendorPortalService';

/**
 * Fiori Elements Annotations for Vendor Payment Status App
 * List Report + Object Page pattern
 */
annotate VendorPortalService.Payments with @(
  UI: {
    // List Report Page
    SelectionFields: [
      InvoiceNumber,
      PurchaseOrderNumber,
      Status,
      InvoiceDate
    ],
    
    LineItem: [
      {
        $Type: 'UI.DataField',
        Value: InvoiceNumber,
        Label: 'Invoice Number'
      },
      {
        $Type: 'UI.DataField',
        Value: PurchaseOrderNumber,
        Label: 'PO Number'
      },
      {
        $Type: 'UI.DataField',
        Value: InvoiceDate,
        Label: 'Invoice Date'
      },
      {
        $Type: 'UI.DataField',
        Value: InvoiceAmount,
        Label: 'Amount'
      },
      {
        $Type: 'UI.DataField',
        Value: Currency,
        Label: 'Currency'
      },
      {
        $Type: 'UI.DataFieldForAnnotation',
        Target: '@UI.DataPoint#Status',
        Label: 'Payment Status'
      },
      {
        $Type: 'UI.DataField',
        Value: ScheduledPaymentDate,
        Label: 'Scheduled Date'
      },
      {
        $Type: 'UI.DataField',
        Value: PaymentMethod,
        Label: 'Payment Method'
      }
    ],
    
    // Object Page Header
    HeaderInfo: {
      TypeName: 'Payment',
      TypeNamePlural: 'Payments',
      Title: {
        $Type: 'UI.DataField',
        Value: InvoiceNumber
      },
      Description: {
        $Type: 'UI.DataField',
        Value: PurchaseOrderNumber
      }
    },
    
    // Header Facets (KPIs)
    HeaderFacets: [
      {
        $Type: 'UI.ReferenceFacet',
        Target: '@UI.DataPoint#Amount',
        Label: 'Invoice Amount'
      },
      {
        $Type: 'UI.ReferenceFacet',
        Target: '@UI.DataPoint#Status',
        Label: 'Payment Status'
      },
      {
        $Type: 'UI.ReferenceFacet',
        Target: '@UI.DataPoint#ScheduledDate',
        Label: 'Scheduled Payment'
      }
    ],
    
    // Data Points for visualization
    DataPoint#Amount: {
      Value: InvoiceAmount,
      Title: 'Invoice Amount',
      ValueFormat: {
        NumberOfFractionalDigits: 2
      }
    },
    
    DataPoint#Status: {
      Value: Status,
      Title: 'Payment Status',
      Criticality: StatusCriticality,
      CriticalityRepresentation: #WithIcon
    },
    
    DataPoint#ScheduledDate: {
      Value: ScheduledPaymentDate,
      Title: 'Scheduled Payment Date'
    },
    
    // Object Page Sections
    Facets: [
      {
        $Type: 'UI.ReferenceFacet',
        ID: 'PaymentDetails',
        Label: 'Payment Details',
        Target: '@UI.FieldGroup#PaymentDetails'
      },
      {
        $Type: 'UI.ReferenceFacet',
        ID: 'InvoiceDetails',
        Label: 'Invoice Details',
        Target: '@UI.FieldGroup#InvoiceDetails'
      },
      {
        $Type: 'UI.ReferenceFacet',
        ID: 'PurchaseOrderDetails',
        Label: 'Purchase Order',
        Target: '@UI.FieldGroup#PurchaseOrderDetails'
      },
      {
        $Type: 'UI.ReferenceFacet',
        ID: 'BankDetails',
        Label: 'Bank Details',
        Target: '@UI.FieldGroup#BankDetails'
      },
      {
        $Type: 'UI.ReferenceFacet',
        ID: 'Timeline',
        Label: 'Payment Timeline',
        Target: 'PaymentTimeline/@UI.LineItem'
      }
    ],
    
    FieldGroup#PaymentDetails: {
      Data: [
        {
          $Type: 'UI.DataField',
          Value: PaymentAdviceNumber,
          Label: 'Payment Advice Number'
        },
        {
          $Type: 'UI.DataField',
          Value: PaymentMethod,
          Label: 'Payment Method'
        },
        {
          $Type: 'UI.DataField',
          Value: PaymentDate,
          Label: 'Payment Date'
        },
        {
          $Type: 'UI.DataField',
          Value: ScheduledPaymentDate,
          Label: 'Scheduled Payment Date'
        },
        {
          $Type: 'UI.DataField',
          Value: PaidAmount,
          Label: 'Paid Amount'
        },
        {
          $Type: 'UI.DataField',
          Value: Currency,
          Label: 'Currency'
        }
      ]
    },
    
    FieldGroup#InvoiceDetails: {
      Data: [
        {
          $Type: 'UI.DataField',
          Value: InvoiceNumber,
          Label: 'Invoice Number'
        },
        {
          $Type: 'UI.DataField',
          Value: InvoiceDate,
          Label: 'Invoice Date'
        },
        {
          $Type: 'UI.DataField',
          Value: InvoiceAmount,
          Label: 'Invoice Amount'
        },
        {
          $Type: 'UI.DataField',
          Value: TaxAmount,
          Label: 'GST Amount'
        },
        {
          $Type: 'UI.DataField',
          Value: NetAmount,
          Label: 'Net Amount'
        },
        {
          $Type: 'UI.DataField',
          Value: VerificationStatus,
          Label: 'Verification Status'
        }
      ]
    },
    
    FieldGroup#PurchaseOrderDetails: {
      Data: [
        {
          $Type: 'UI.DataField',
          Value: PurchaseOrderNumber,
          Label: 'PO Number'
        },
        {
          $Type: 'UI.DataField',
          Value: PurchaseOrderDate,
          Label: 'PO Date'
        },
        {
          $Type: 'UI.DataField',
          Value: PurchaseOrderValue,
          Label: 'PO Value'
        },
        {
          $Type: 'UI.DataField',
          Value: PaymentTerms,
          Label: 'Payment Terms'
        }
      ]
    },
    
    FieldGroup#BankDetails: {
      Data: [
        {
          $Type: 'UI.DataField',
          Value: BankName,
          Label: 'Bank Name'
        },
        {
          $Type: 'UI.DataField',
          Value: AccountNumber,
          Label: 'Account Number'
        },
        {
          $Type: 'UI.DataField',
          Value: IFSCCode,
          Label: 'IFSC Code'
        },
        {
          $Type: 'UI.DataField',
          Value: PaymentReference,
          Label: 'Payment Reference / UTR'
        }
      ]
    }
  }
) {
  // Virtual fields for criticality calculation
  StatusCriticality: Integer @(
    UI.Hidden: true,
    Core.Computed: true
  );
};

// Status value help with color coding
annotate VendorPortalService.Payments with {
  Status @(
    Common: {
      Text: StatusText,
      TextArrangement: #TextOnly,
      ValueList: {
        CollectionPath: 'PaymentStatus',
        Parameters: [
          {
            $Type: 'Common.ValueListParameterInOut',
            LocalDataProperty: Status,
            ValueListProperty: 'code'
          },
          {
            $Type: 'Common.ValueListParameterDisplayOnly',
            ValueListProperty: 'description'
          }
        ]
      }
    },
    UI: {
      // Color coding based on status
      CriticalityCalculation: {
        ImprovementDirection: #Maximize,
        DeviationRangeLowValue: 1,
        ToleranceRangeLowValue: 2
      }
    }
  );
  
  InvoiceAmount @(
    Measures.ISOCurrency: Currency,
    Common.Label: 'Invoice Amount'
  );
  
  PaidAmount @(
    Measures.ISOCurrency: Currency,
    Common.Label: 'Paid Amount'
  );
  
  InvoiceDate @(
    Common.Label: 'Invoice Date'
  );
  
  ScheduledPaymentDate @(
    Common.Label: 'Scheduled Payment Date'
  );
  
  PaymentDate @(
    Common.Label: 'Payment Date'
  );
}

// Payment Timeline annotations
annotate VendorPortalService.PaymentTimeline with @(
  UI: {
    LineItem: [
      {
        $Type: 'UI.DataField',
        Value: EventDate,
        Label: 'Date'
      },
      {
        $Type: 'UI.DataField',
        Value: Event,
        Label: 'Event'
      },
      {
        $Type: 'UI.DataField',
        Value: Status,
        Label: 'Status'
      },
      {
        $Type: 'UI.DataField',
        Value: Comments,
        Label: 'Comments'
      },
      {
        $Type: 'UI.DataField',
        Value: User,
        Label: 'Performed By'
      }
    ]
  }
);

/**
 * Custom JavaScript Controller for additional functionality
 */
sap.ui.define([
  "sap/ui/core/mvc/Controller",
  "sap/m/MessageToast",
  "sap/ui/model/Filter",
  "sap/ui/model/FilterOperator"
], function(Controller, MessageToast, Filter, FilterOperator) {
  "use strict";

  return Controller.extend("com.techvista.vendorportal.PaymentStatus", {
    
    /**
     * Refresh payment status from S/4HANA
     */
    onRefreshPaymentStatus: function() {
      const oList = this.byId("paymentList");
      const oBinding = oList.getBinding("items");
      
      oBinding.refresh();
      MessageToast.show("Payment status refreshed");
    },

    /**
     * Download payment advice PDF
     */
    onDownloadPaymentAdvice: function(oEvent) {
      const oContext = oEvent.getSource().getBindingContext();
      const sPaymentAdviceNumber = oContext.getProperty("PaymentAdviceNumber");
      
      // Call document service to get PDF
      const sUrl = `/document-service/payment-advice/${sPaymentAdviceNumber}`;
      
      fetch(sUrl)
        .then(response => response.blob())
        .then(blob => {
          const url = window.URL.createObjectURL(blob);
          const a = document.createElement('a');
          a.href = url;
          a.download = `Payment_Advice_${sPaymentAdviceNumber}.pdf`;
          a.click();
          window.URL.revokeObjectURL(url);
        })
        .catch(error => {
          MessageToast.show("Error downloading payment advice");
          console.error(error);
        });
    },

    /**
     * Export to Excel
     */
    onExportToExcel: function() {
      const oTable = this.byId("paymentTable");
      const oBinding = oTable.getBinding("items");
      
      // Get all data
      oBinding.requestContexts(0, oBinding.getLength()).then(aContexts => {
        const aData = aContexts.map(oContext => oContext.getObject());
        
        // Convert to Excel using SheetJS
        const ws = XLSX.utils.json_to_sheet(aData);
        const wb = XLSX.utils.book_new();
        XLSX.utils.book_append_sheet(wb, ws, "Payments");
        
        XLSX.writeFile(wb, `Payment_Status_${new Date().toISOString().split('T')[0]}.xlsx`);
      });
    },

    /**
     * Filter by overdue payments
     */
    onShowOverdue: function() {
      const oList = this.byId("paymentList");
      const oBinding = oList.getBinding("items");
      
      const aFilters = [
        new Filter({
          filters: [
            new Filter("Status", FilterOperator.EQ, "PENDING"),
            new Filter("ScheduledPaymentDate", FilterOperator.LT, new Date())
          ],
          and: true
        })
      ];
      
      oBinding.filter(aFilters);
      MessageToast.show("Showing overdue payments");
    },

    /**
     * Clear all filters
     */
    onClearFilters: function() {
      const oList = this.byId("paymentList");
      const oBinding = oList.getBinding("items");
      
      oBinding.filter([]);
      MessageToast.show("Filters cleared");
    }
  });
});
