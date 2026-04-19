sap.ui.define([
  "sap/ui/core/mvc/Controller",
  "sap/m/MessageToast",
  "sap/ui/model/json/JSONModel"
], function (Controller, MessageToast, JSONModel) {
  "use strict";

  return Controller.extend("com.techvista.mobile.sales.controller.Main", {
    
    onInit: function () {
      // Initialize local model for customer and product data
      const oModel = new JSONModel({
        customer: {},
        products: [],
        cart: [],
        selectedCustomer: null
      });
      this.getView().setModel(oModel, "local");
      
      // Load initial data
      this._loadCustomers();
      this._loadProducts();
    },

    /**
     * Load customer master data from S/4HANA OData service
     */
    _loadCustomers: function () {
      const oDataModel = this.getView().getModel(); // Main OData model
      
      oDataModel.read("/CustomerSet", {
        filters: [
          new sap.ui.model.Filter("SalesOrg", "EQ", "SO01")
        ],
        success: (oData) => {
          this.getView().getModel("local").setProperty("/customers", oData.results);
          MessageToast.show("Customers loaded successfully");
        },
        error: (oError) => {
          MessageToast.show("Error loading customers");
          console.error(oError);
        }
      });
    },

    /**
     * Load product catalog from S/4HANA
     */
    _loadProducts: function () {
      const oDataModel = this.getView().getModel();
      
      oDataModel.read("/MaterialSet", {
        filters: [
          new sap.ui.model.Filter("MaterialType", "EQ", "FERT"), // Finished products
          new sap.ui.model.Filter("Plant", "EQ", "P001")
        ],
        success: (oData) => {
          // Enhance with pricing and ATP
          const aProducts = oData.results.map(product => ({
            ...product,
            Price: this._getProductPrice(product.MaterialNumber),
            ATP: this._checkATP(product.MaterialNumber)
          }));
          
          this.getView().getModel("local").setProperty("/products", aProducts);
          MessageToast.show(`${aProducts.length} products loaded`);
        },
        error: (oError) => {
          MessageToast.show("Error loading products");
          console.error(oError);
        }
      });
    },

    /**
     * Get pricing from pricing condition records
     */
    _getProductPrice: function (sMaterialNumber) {
      // In real implementation, this would call pricing OData service
      // For now, returning mock data
      return {
        BasePrice: 25000,
        Currency: "INR",
        DiscountPercent: 0
      };
    },

    /**
     * Check Available-to-Promise quantity
     */
    _checkATP: function (sMaterialNumber) {
      // Call ATP check function module via OData
      // Mock response
      return {
        AvailableQuantity: 150,
        Unit: "EA",
        AvailableDate: new Date()
      };
    },

    /**
     * Handle customer selection
     */
    onCustomerSelect: function (oEvent) {
      const oSelectedItem = oEvent.getParameter("listItem");
      const oCustomer = oSelectedItem.getBindingContext("local").getObject();
      
      this.getView().getModel("local").setProperty("/selectedCustomer", oCustomer);
      
      // Load customer's credit status
      this._checkCreditLimit(oCustomer.CustomerNumber);
      
      // Navigate to product catalog
      this.getView().byId("mainNavContainer").to(this.getView().byId("productPage"));
    },

    /**
     * Check customer credit limit
     */
    _checkCreditLimit: function (sCustomerNumber) {
      const oDataModel = this.getView().getModel();
      
      oDataModel.read(`/CustomerSet('${sCustomerNumber}')/CreditData`, {
        success: (oData) => {
          const oLocalModel = this.getView().getModel("local");
          const oCustomer = oLocalModel.getProperty("/selectedCustomer");
          oCustomer.CreditLimit = oData.CreditLimit;
          oCustomer.CreditExposure = oData.CreditExposure;
          oCustomer.AvailableCredit = oData.CreditLimit - oData.CreditExposure;
          oLocalModel.setProperty("/selectedCustomer", oCustomer);
        },
        error: (oError) => {
          MessageToast.show("Error checking credit limit");
        }
      });
    },

    /**
     * Add product to cart
     */
    onAddToCart: function (oEvent) {
      const oProduct = oEvent.getSource().getBindingContext("local").getObject();
      const oLocalModel = this.getView().getModel("local");
      const aCart = oLocalModel.getProperty("/cart");
      
      // Check if product already in cart
      const iExistingIndex = aCart.findIndex(item => 
        item.MaterialNumber === oProduct.MaterialNumber
      );
      
      if (iExistingIndex >= 0) {
        // Increment quantity
        aCart[iExistingIndex].Quantity += 1;
      } else {
        // Add new item
        aCart.push({
          MaterialNumber: oProduct.MaterialNumber,
          MaterialDescription: oProduct.MaterialDescription,
          Quantity: 1,
          Price: oProduct.Price.BasePrice,
          Currency: oProduct.Price.Currency,
          NetValue: oProduct.Price.BasePrice,
          Plant: "P001"
        });
      }
      
      oLocalModel.setProperty("/cart", aCart);
      MessageToast.show(`${oProduct.MaterialDescription} added to cart`);
    },

    /**
     * Create quotation in S/4HANA
     */
    onCreateQuotation: function () {
      const oLocalModel = this.getView().getModel("local");
      const oCustomer = oLocalModel.getProperty("/selectedCustomer");
      const aCart = oLocalModel.getProperty("/cart");
      
      if (!oCustomer || aCart.length === 0) {
        MessageToast.show("Please select customer and add products");
        return;
      }

      // Prepare quotation payload
      const oQuotation = {
        SalesDocType: "QT",
        SalesOrg: "SO01",
        DistChannel: "10",
        Division: "01",
        SoldToParty: oCustomer.CustomerNumber,
        PurchaseOrderByCustomer: "",
        RequestedDeliveryDate: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000), // 7 days
        Items: aCart.map((item, index) => ({
          ItemNumber: String((index + 1) * 10).padStart(6, '0'),
          MaterialNumber: item.MaterialNumber,
          RequestedQuantity: item.Quantity,
          RequestedQuantityUnit: "EA",
          Plant: item.Plant
        }))
      };

      // Post to S/4HANA OData service
      const oDataModel = this.getView().getModel();
      
      oDataModel.create("/QuotationSet", oQuotation, {
        success: (oData) => {
          MessageToast.show(`Quotation ${oData.QuotationNumber} created successfully!`);
          
          // Clear cart
          oLocalModel.setProperty("/cart", []);
          
          // Navigate back
          this.getView().byId("mainNavContainer").back();
        },
        error: (oError) => {
          MessageToast.show("Error creating quotation");
          console.error(oError);
        }
      });
    },

    /**
     * Create sales order directly
     */
    onCreateSalesOrder: function () {
      const oLocalModel = this.getView().getModel("local");
      const oCustomer = oLocalModel.getProperty("/selectedCustomer");
      const aCart = oLocalModel.getProperty("/cart");
      
      if (!oCustomer || aCart.length === 0) {
        MessageToast.show("Please select customer and add products");
        return;
      }

      // Check credit limit
      const fTotalValue = aCart.reduce((sum, item) => sum + item.NetValue, 0);
      if (fTotalValue > oCustomer.AvailableCredit) {
        MessageToast.show("Order value exceeds available credit limit!");
        return;
      }

      // Prepare sales order payload
      const oSalesOrder = {
        SalesDocType: "OR",
        SalesOrg: "SO01",
        DistChannel: "10",
        Division: "01",
        SoldToParty: oCustomer.CustomerNumber,
        PurchaseOrderByCustomer: "",
        RequestedDeliveryDate: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
        Items: aCart.map((item, index) => ({
          ItemNumber: String((index + 1) * 10).padStart(6, '0'),
          MaterialNumber: item.MaterialNumber,
          RequestedQuantity: item.Quantity,
          RequestedQuantityUnit: "EA",
          Plant: item.Plant,
          NetPrice: item.Price
        }))
      };

      const oDataModel = this.getView().getModel();
      
      oDataModel.create("/SalesOrderSet", oSalesOrder, {
        success: (oData) => {
          MessageToast.show(`Sales Order ${oData.SalesOrderNumber} created successfully!`);
          
          // Send notification via BTP
          this._sendNotification(oData.SalesOrderNumber, oCustomer.Email);
          
          // Clear cart
          oLocalModel.setProperty("/cart", []);
          
          // Navigate back
          this.getView().byId("mainNavContainer").back();
        },
        error: (oError) => {
          MessageToast.show("Error creating sales order");
          console.error(oError);
        }
      });
    },

    /**
     * Send order confirmation notification
     */
    _sendNotification: function (sSalesOrderNumber, sCustomerEmail) {
      // Call BTP notification service
      fetch("/notification-service/send", {
        method: "POST",
        headers: {
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          to: sCustomerEmail,
          subject: `Order Confirmation - ${sSalesOrderNumber}`,
          template: "order_confirmation",
          data: {
            orderNumber: sSalesOrderNumber
          }
        })
      });
    },

    /**
     * View customer's order history
     */
    onViewOrderHistory: function () {
      const oCustomer = this.getView().getModel("local").getProperty("/selectedCustomer");
      
      const oDataModel = this.getView().getModel();
      oDataModel.read("/SalesOrderSet", {
        filters: [
          new sap.ui.model.Filter("SoldToParty", "EQ", oCustomer.CustomerNumber)
        ],
        success: (oData) => {
          this.getView().getModel("local").setProperty("/orderHistory", oData.results);
          // Open dialog to show history
          MessageToast.show(`Found ${oData.results.length} orders`);
        }
      });
    },

    /**
     * Capture GPS location for visit tracking
     */
    _captureLocation: function () {
      if (navigator.geolocation) {
        navigator.geolocation.getCurrentPosition(
          (position) => {
            const oLocation = {
              latitude: position.coords.latitude,
              longitude: position.coords.longitude,
              timestamp: new Date()
            };
            
            // Log visit in BTP
            this._logCustomerVisit(oLocation);
          },
          (error) => {
            console.error("Geolocation error:", error);
          }
        );
      }
    },

    /**
     * Log customer visit in BTP for analytics
     */
    _logCustomerVisit: function (oLocation) {
      const oCustomer = this.getView().getModel("local").getProperty("/selectedCustomer");
      
      fetch("/visit-tracking/log", {
        method: "POST",
        headers: {
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          salesRepId: this._getSalesRepId(),
          customerId: oCustomer.CustomerNumber,
          location: oLocation,
          visitType: "field_visit"
        })
      });
    },

    /**
     * Get current sales rep ID
     */
    _getSalesRepId: function () {
      // In production, get from user session
      return "SR001";
    }
  });
});
