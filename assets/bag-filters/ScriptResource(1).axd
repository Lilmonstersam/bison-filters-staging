/// <reference path="core.js" />

// Ensure root namespaces are existing
Type.registerNamespace('ise.Products');

ise.Products.ProductController = {
    initialize : function() {
        this.products = new Array();
        this.observers = new Array();
    },
    
    registerProduct : function(product) {
        if(product) {
            this.products[product.getId()] = product;
            this.notifyObservers(product);
            return product;
        }
    },
    
    getProduct : function(id) { return this.products[id]; },
    
    addObserver : function(observer) {
        if(observer) { this.observers[this.observers.length] = observer; }
    },
    
    notifyObservers : function(product) {
        for(var ctr=0; ctr< this.observers.length; ctr++) {
            this.observers[ctr].notify(product);
        }
    },

    getMinPrice: function () {
        var prices = [];
        for (var i = 0; i < this.products.length; i++) {
            var product = this.products[i];
            if (product) {
                var price = this.getProduct(product.id).getPrice();
                var promo = this.getProduct(product.id).getPromotionalPrice();
                if (price > 0) {
                    prices.push(price);
                }
                if (promo > 0) {
                    prices.push(promo);
                }
            }
        }
        var min = Math.min.apply(Math, prices);
        return Math.floor(min);
    },
    getMaxPrice: function () {
        var prices = [];
        for (var i = 0; i < this.products.length; i++) {
            var product = this.products[i];
            if (product) {
                var price = this.getProduct(product.id).getPrice();
                var promo = this.getProduct(product.id).getPromotionalPrice();
                if (price > 0) {
                    prices.push(price);
                }
                if (promo > 0) {
                    prices.push(promo);
                }
            }
        }
        var max = Math.max.apply(Math, prices);
        return Math.ceil(max);
    },
}

ise.Products.ProductController.initialize();

ise.Products.ImagePreLoader = function(id) {
    this.id = id;
    this.images = new Array();
    this.preLoadingCompleteEventHandlers = new Array();
}
ise.Products.ImagePreLoader.registerClass('ise.Products.ImagePreLoader');
ise.Products.ImagePreLoader.prototype = {
    add : function(img) { this.images.push(img); },
    
    addPreloadingCompleteEventHandler : function(handler) {
        this.preLoadingCompleteEventHandlers.push(handler);
    },
    
    process : function() {
        var lambda = Function.createDelegate(this, this.doProcess);
        this.doProcess(lambda);
    },
    
    doProcess : function(lambda) {
        if (this.images.length > 0) 
        {
            var recurse = function () { if (lambda) { lambda(lambda) }; }
            var current = this.images.pop();
            if (current && current.src) 
            {
            // check status 200 or 404
                var transport = jQuery.ajax({ type: "get", url: current.src})
                    .done(function (data, textStatus, xhr) {
                        current.exists = (200 == xhr.status);
                        recurse();
                    })
                    .fail(function (xhr, textStatus, errorThrown) {
                        current.exists = false;
                        recurse();
                    });
            }
            else 
            {
                recurse();
            }
        }
        else 
        {
            this.onPreloadingComplete();
        }
    },
    
    onPreloadingComplete : function() {
        for(var ctr=0;ctr<this.preLoadingCompleteEventHandlers.length; ctr++) {
            var handler = this.preLoadingCompleteEventHandlers[ctr];
            handler(this);
        }
    }
}

ise.Products.Product = function (id, itemCode, itemType) {
    this.id = id;
    this.itemCode = itemCode;
    this.itemType = itemType;
    this.currentUnitMeasure = null;
    this.price = null;
    this.imageData = null;
    this.descriptionData = null;

    this.priceChangedEventHandlers = new Array();
    this.attributeChangedEventHandlers = new Array();
    this.unitMeasures = new Array();
    this.unitMeasureChangedEventHandlers = new Array();
    this.skuChangedEventHandlers = new Array();

    this.restrictedQuantities = null;
    this.minQuantity = 0;
    this.hidePriceUntilCart = false;
    this.kitDiscount = 0;

    this.imagesLoadedEventHandlers = new Array();

    this.hasVat = false;
    this.vatSetting = ise.Constants.VAT_SETTING_EXCLUSIVE;

    this.showBuyButton = true;
    this.isCallToOrder = false;

    this.QuantityRegEx = null;
    this.QuantityDecimalSeparator = null;
    this.QuantityDecimalZero = null;
    this.imageZoomOption = null;

    this.onMatrixItemAssignmentSuccessful = null;
    this.onMatrixItemAssignmentSuccessfulForGiftRegistryOptions = null;
    this.onMatrixItemAssignmentSuccessfulForPriceDrop = null;
    this.onMatrixItemAssignmentSuccessfulForItemAvailability = null;

    this.isDontEarnPoints = false;
    this.upcCode = 0;
}
ise.Products.Product.registerClass('ise.Products.Product');
ise.Products.Product.prototype = {
    setUnitMeasureIntrinsics: function (unitMeasures) {
        this.unitMeasures = unitMeasures;
        if (this.unitMeasures.length > 0) {
            this.setUnitMeasure(this.unitMeasures[0].code);
            this.currentUnitMeasure.freestock = '';
        }
        this.onAttributeChanged();
    },

    getUnitMeasures: function () { return this.unitMeasures; },

    getId: function () { return this.id; },

    getItemCode: function () { return this.itemCode; },

    getItemType: function () { return this.itemType; },

    getUnitMeasure: function () { return this.currentUnitMeasure.code; },

    getUnitMeasureQuantity: function () { return this.currentUnitMeasure.unitMeasureQuantity; },

    getPrice: function () { return this.currentUnitMeasure.price; },

    getPriceFormatted: function () { return this.currentUnitMeasure.priceFormatted; },

    getPromotionalPrice: function () { return this.currentUnitMeasure.promotionalPrice; },

    getPromotionalPriceFormatted: function () { return this.currentUnitMeasure.promotionalPriceFormatted; },

    hasPromotionalPrice: function () { return this.currentUnitMeasure.hasPromotionalPrice; },

    getHasDiscount: function () { return this.currentUnitMeasure.hasDiscount; },

    getOriginalSalePrice: function () { return this.currentUnitMeasure.originalSalePrice; },

    getOriginalSalePriceFormatted: function () { return this.currentUnitMeasure.originalSalePriceFormatted; },

    getUPCCode: function () { return this.currentUnitMeasure.upcCode; },

    getHasVat: function () { return this.hasVat; },

    setHasVat: function (hasVat) { this.hasVat = hasVat; },

    getVatSetting: function () { return this.vatSetting; },

    setVatSetting: function (vatSetting) { this.vatSetting = vatSetting; },

    getVat: function () { return this.currentUnitMeasure.tax; },

    getFreeStock: function () {
        var param = new Object();
        param.itemCode = this.getItemCode();
        param.unitMeasureCode = this.getUnitMeasure();
        var thisObject = this;
        if (thisObject.currentUnitMeasure.freestock == '' || thisObject.currentUnitMeasure.freestock == undefined) {
            $.ajax({
                type: "POST",
                url: "ActionService.asmx/GetInventoryFreeStock",
                data: JSON.stringify(param),
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                async: false,
                success: function (result) {
                    thisObject.currentUnitMeasure.freestock = result.d;
                },
                fail: function (result) {
                    thisObject.currentUnitMeasure.freestock = 0;
                }
            });
        }
        return thisObject.currentUnitMeasure.freestock;
    },

    hasAvailableStock: function () {
        var nFreeStock = this.getFreeStock();
        var nFreeTemp = Math.floor(nFreeStock);

        nFreeTemp += '';
        nFreeArray = nFreeTemp.split('.');
        nFreeItem = nFreeArray[0];
        nFreeActual = nFreeArray.length > 1 ? '.' + nFreeArray[1] : '';

        var nRegExp = /(\d+)(\d{3})/;
        while (nRegExp.test(nFreeItem)) {
            nFreeItem = nFreeItem.replace(nRegExp, '$1' + ',' + '$2');
        }
        nFreeStock = nFreeItem + nFreeActual;
        // remove comma during comparison prevent NAN
        return Number(nFreeStock.toString().replace(/[^\d\.\-\ ]/g, '')) > 0;
    },

    getExpectedShippingDate: function () {
        var shipDate = "";
        $.ajax({
            type: "POST",
            url: "ActionService.asmx/GetExpectedShippingDate",
            data: JSON.stringify({ "itemCode": this.getItemCode().toString() }),
            dataType: "json",
            async: false,
            contentType: "application/json; charset=utf-8",
            success: function (result) {
                shipDate = result.d;
            },
            fail: function (result) {
            }
        });
        return shipDate;
    },

    hasRestrictedQuantities: function () { return null != this.restrictedQuantities && this.restrictedQuantities.length > 0; },

    getRestrictedQuantities: function () { return this.restrictedQuantities; },

    setRestrictedQuantities: function (quantities) { this.restrictedQuantities = quantities; },

    setMinimumOrderQuantity: function (qty) { this.minQuantity = qty; },

    getMinimumOrderQuantity: function () { return this.minQuantity; },

    setKitDiscount: function (kitdiscount) { this.kitdiscount = kitdiscount; },

    getKitDiscount: function () { return this.kitdiscount; },

    setHidePriceUntilCart: function (hide) { this.hidePriceUntilCart = hide; },

    getHidePriceUntilCart: function () { return this.hidePriceUntilCart; },

    setShowBuyButton: function (show) { this.showBuyButton = show; },

    getShowBuyButton: function () { return this.showBuyButton; },

    setIsCallToOrder: function (value) { this.isCallToOrder = value; },

    getIsCallToOrder: function () { return this.isCallToOrder; },

    setImageZoomOption: function (option) { this.imageZoomOption = option; },

    setStockIndicator: function (id) {
        var param = new Object();
        param.itemCode = this.getItemCode();
        param.unitMeasureCode = this.getUnitMeasure();
        var thisObject = this;

        //   alert(param.itemCode + '====' + thisObject.itemCode);

        if (thisObject.itemType == "Matrix Group")
        {
            var isMatrixGroup = true;

            for (var i = 0; i < thisObject.matrixProducts.length; i++) {
                if (thisObject.matrixProducts[i].itemCode === param.itemCode) {
                    isMatrixGroup = false;
                    break;
                }
            }

            if (isMatrixGroup === true) {
                return;
            }
        }
       
  

        var lblStockHint = $getElement('lblStockHint_' + id);
        var imgStockHint = $getElement('imgStockHint_' + id);
        var pnlShippingDate = $getElement('pnlDisplayExpShipDate_' + id);

        var spanStockHint = $getElement('spanStockHint_' + id);

        $.ajax({
            type: "POST",
            url: "ActionService.asmx/GetInventoryFreeStock",
            data: JSON.stringify(param),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            async: true,
            success: function (result) {

                thisObject.currentUnitMeasure.freestock = result.d;
                var showStockHints = imgStockHint.style.visibility != 'hidden';
                var showActualInventory = lblStockHint.style.visibility != 'hidden';
                if (showActualInventory) { showStockHints = false; imgStockHint.style.visibility = 'hidden'; }

                // checked if FreeStock is greater than zero
                lblStockHint.innerHTML = '';

                if (thisObject.currentUnitMeasure.freestock > 0) {
                    var nFreeStock = thisObject.currentUnitMeasure.freestock;
                    var nFreeTemp = Math.floor(nFreeStock);

                    nFreeTemp += '';
                    nFreeArray = nFreeTemp.split('.');
                    nFreeItem = nFreeArray[0];
                    nFreeActual = nFreeArray.length > 1 ? '.' + nFreeArray[1] : '';

                    var nRegExp = /(\d+)(\d{3})/;
                    while (nRegExp.test(nFreeItem)) {
                        nFreeItem = nFreeItem.replace(nRegExp, '$1' + ',' + '$2');
                    }
                    nFreeStock = nFreeItem + nFreeActual;
                    lblStockHint.style.display = '';
                    lblStockHint.innerHTML = nFreeStock + ' ' + ise.StringResource.getString('showproduct.aspx.47');

                    if (showActualInventory) { imgStockHint.style.visibility = 'hidden'; }
                    if (Number(nFreeStock.toString().replace(/[^\d\.\-\ ]/g, '')) > 0) {
                        if (showStockHints) {
                            //imgStockHint.src = 'images/instock.png';
                            //imgStockHint.style.visibility = 'visible';
                            
                            $(spanStockHint).html(ise.StringResource.getString('showproduct.aspx.90')).removeClass('out-of-stock').addClass("in-stock");
                            if (pnlShippingDate != undefined) {
                                pnlShippingDate.style.visibility = 'hidden';
                            }
                        }
                    }
                    else {
                        //imgStockHint.style.visibility = 'visible';
                        //imgStockHint.src = 'images/outofstock.png';
                        $(spanStockHint).html(ise.StringResource.getString('showproduct.aspx.91')).removeClass('in-stock').addClass("out-of-stock");
                        lblStockHint.style.display = 'none';
                        if (pnlShippingDate != undefined) {
                            pnlShippingDate.style.visibility = 'show';
                        }
                    }
                }
                else {
                    //imgStockHint.style.visibility = 'visible';
                    //imgStockHint.src = 'images/outofstock.png';
                    $(spanStockHint).html(ise.StringResource.getString('showproduct.aspx.91')).removeClass('in-stock').addClass("out-of-stock");
                    lblStockHint.style.display = 'none';
                    if (pnlShippingDate != undefined) {
                        pnlShippingDate.style.visibility = 'show';
                    }
                }
            },
            fail: function (result) {
                //imgStockHint.style.visibility = 'visible';
                //imgStockHint.src = 'images/outofstock.png';
                $(spanStockHint).html(ise.StringResource.getString('showproduct.aspx.91')).removeClass('in-stock').addClass("out-of-stock");
                lblStockHint.style.display = 'none';
                if (pnlShippingDate != undefined) {
                    pnlShippingDate.style.visibility = 'show';
                }
            }
        });


        // expected ship date for matrix items...
        if (this.getItemType() == "Matrix Group") {
            var pnlShipDate = $getElement("DisplayExpectedShipDate");
            var expShipDate = this.getExpectedShippingDate();
            if (expShipDate != null && expShipDate != "") {
                var txt = ise.StringResource.getString("showproduct.aspx.48");
                pnlShipDate.innerHTML = "<div class='errorLg'>" + txt.replace("{0}", expShipDate) + "</div>";
                pnlShipDate.style.display = 'block';
            }
            else {
                pnlShipDate.style.display = 'none';
            }
        }

        // hide stock hint if ther is an available p.o. due date
        var expShipDate = this.getExpectedShippingDate();
        if (expShipDate != null && expShipDate != "") {
            spanStockHint.style.display= 'none';
        } else {
            spanStockHint.style.display = '';
        }
    },

    getImageZoomOption: function () { return this.imageZoomOption; },

    setUnitMeasure: function (unitMeasure) {
        for (var ctr = 0; ctr < this.unitMeasures.length; ctr++) {
            var currentUnitMeasure = this.unitMeasures[ctr];
            if (currentUnitMeasure.code == unitMeasure) {
                this._setCurrentUnitMeasure(currentUnitMeasure);
            }
        }
        this.onUnitMeasureChanged();
    },

    addUnitMeasureChangedEventHandler: function (handler) { this.unitMeasureChangedEventHandlers[this.unitMeasureChangedEventHandlers.length] = handler; },

    onUnitMeasureChanged: function () {
        for (var ctr = 0; ctr < this.unitMeasureChangedEventHandlers.length; ctr++) {
            var handler = this.unitMeasureChangedEventHandlers[ctr];
            handler(this);
        }
    },

    _setCurrentUnitMeasure: function (unitMeasure) {
        this.currentUnitMeasure = unitMeasure;
        this.onPriceChanged();
        this.onSKUChanged();
    },

    addPriceChangedEventHandler: function (handler) { this.priceChangedEventHandlers[this.priceChangedEventHandlers.length] = handler; },

    addSKUChangedEventHandler: function (handler) { this.skuChangedEventHandlers[this.skuChangedEventHandlers.length] = handler; },

    addAttributeChangedEventHandler: function (handler) { this.attributeChangedEventHandlers[this.attributeChangedEventHandlers.length] = handler; },

    onPriceChanged: function () {
        for (var ctr = 0; ctr < this.priceChangedEventHandlers.length; ctr++) {
            var handler = this.priceChangedEventHandlers[ctr];
            handler(this);
        }
    },

    onSKUChanged: function () {
        for (var ctr = 0; ctr < this.skuChangedEventHandlers.length; ctr++) {
            var handler = this.skuChangedEventHandlers[ctr];
            handler(this);
        }
    },

    onAttributeChanged: function () {
        for (var ctr = 0; ctr < this.attributeChangedEventHandlers.length; ctr++) {
            var handler = this.attributeChangedEventHandlers[ctr];
            handler(this);
        }
    },

    getImageData: function () { return this.imageData; },

    getDescriptionData: function () { return this.descriptionData; },

    areImagesLoaded: function () { return this.imagesAreLoaded; },

    addImagesLoadedEventHandler: function (handler) { this.imagesLoadedEventHandlers.push(handler); },

    onImagesLoaded: function () {
        for (var ctr = 0; ctr < this.imagesLoadedEventHandlers.length; ctr++) {
            var handler = this.imagesLoadedEventHandlers[ctr];
            handler(this);
        }
    },

    setImageData: function (data) {
        this.imageData = data;
        if (data.isRemote) {
            this.imagesAreLoaded = false;
            this.preLoadImages();
        }
        else {
            this.imagesAreLoaded = true;
        }
    },

    setDescriptionData: function (data) { this.descriptionData = data; },

    preLoadImages: function () {
        if (this.imageData) {
            var loader = new ise.Products.ImagePreLoader(this.id);
            loader.add(this.imageData.medium);
            loader.add(this.imageData.large);
            loader.add(this.imageData.swatch);
            for (var ctr = 0; ctr < 10; ctr++) {
                loader.add(this.imageData.mediumImages[ctr]);
                loader.add(this.imageData.largeImages[ctr]);
                loader.add(this.imageData.microImages[ctr]);
            }

            var handler = Function.createDelegate(this, this.onPreloadingImagesCompleteEventHandler);
            loader.addPreloadingCompleteEventHandler(handler);
            loader.process();
        }
    },

    onPreloadingImagesCompleteEventHandler: function () {
        this.imagesAreLoaded = true;
        this.onImagesLoaded();
    },

    getMediumImage: function (index) {
        if (arguments.length == 0) {
            return this.imageData.medium;
        }
        else {
            return this.imageData.mediumImages[index];
        }
    },

    getLargeImage: function (index) {
        if (arguments.length == 0) {
            return this.imageData.large;
        }
        else {
            return this.imageData.largeImages[index];
        }
    },

    getMicroImage: function (index) { return this.imageData.microImages[index]; },

    serializeToForm: function () { },

    toString: function () { return 'ise.Products.Product'; },

    setQuantityRegEx: function (regExComparer, qtyDecSep, qtyDecZero) {
        this.QuantityRegEx = regExComparer;
        this.QuantityDecimalSeparator = qtyDecSep;
        this.QuantityDecimalZero = qtyDecZero;
    },

    getQuantityRegEx: function () { return this.QuantityRegEx; },

    getQuantityDecimalSeparator: function () { return this.QuantityDecimalSeparator; },

    getQuantityDecimalZero: function () { return this.QuantityDecimalZero; },

    getNumberOfDigitsAfterDecimal: function () { return this.currentUnitMeasure.numberOfDigitsAfterDecimal; },

    setIsDontEarnPoints: function (dontEarn) { this.isDontEarnPoints = dontEarn; }
}

ise.Products.MatrixAttribute = function(code, value){
    this.code = code;
    this.value = value;    
}
ise.Products.MatrixAttribute.registerClass('ise.Products.MatrixAttribute');
ise.Products.MatrixAttribute.prototype = {
    matches : function(other) { return this.code == other.code && this.value == other.value; }
}
ise.Products.MatrixProduct = function(id, itemCode, itemType) {
    ise.Products.MatrixProduct.initializeBase(this, [id, itemCode, itemType]);
    this.attributes = new Array();
}
ise.Products.MatrixProduct.registerClass('ise.Products.MatrixProduct', ise.Products.Product);
ise.Products.MatrixProduct.prototype = {
    setAttributes : function(attributes) {
        this.extractAttributes(attributes);
    },
    
    extractAttributes : function(attributesAsArray) {
        for(var ctr=0; ctr<attributesAsArray.length; ctr++) {
            var definedAttribute = attributesAsArray[ctr];
            var attribute = new ise.Products.MatrixAttribute(definedAttribute.Code, definedAttribute.Value);
            this.attributes.push(attribute);
        }  
    },
    
    getAttributes : function() { return this.attributes; },
    
    hasMatch : function(otherAttribute) {
        var ownAttributes = this.attributes; 
        for(var ctr=0; ctr<ownAttributes.length; ctr++) {
            var ownAttribute = ownAttributes[ctr];
            if(ownAttribute.matches(otherAttribute)) {
                return true;
            }
        }
        return false;
    },
    
    matches : function(selectedAttributes) {
        var matchCount = 0;
        var ownAttributes = this.attributes;
        for(var ctr=0; ctr<selectedAttributes.length; ctr++) {
            var selectedAttribute = selectedAttributes[ctr];
            if(this.hasMatch(selectedAttribute)) {
                matchCount++;
            }
        }
        return selectedAttributes.length == ownAttributes.length && matchCount == ownAttributes.length;
    },
    
    toString : function() { return 'ise.Products.MatrixProduct'; }
}

ise.Products.MatrixGroupProduct = function(id, itemCode, itemType) {
    ise.Products.MatrixGroupProduct.initializeBase(this, [id, itemCode, itemType]);
    
    this.matrixProducts = new Array();
    this.interChangeEventHandlers = new Array();
    
    this.attributes = null;
    this.selectedMatrixProduct = null;
    this.matrixProductsWithImagesPreloaded = 0;        
    this.onImagesLoaded = this.onMatrixImagesLoaded;
}
ise.Products.MatrixGroupProduct.registerClass('ise.Products.MatrixGroupProduct', ise.Products.Product);
ise.Products.MatrixGroupProduct.prototype = {
    onMatrixImagesLoaded: function () {
        if (this.matrixProductsWithImagesPreloaded == this.matrixProducts.length) {
            for (var ctr = 0; ctr < this.imagesLoadedEventHandlers.length; ctr++) {
                var handler = this.imagesLoadedEventHandlers[ctr];
                handler(this);
            }
        }
    },

    registerMatrixProduct: function (product) {
        this.matrixProducts[this.matrixProducts.length] = product;
        var handler = Function.createDelegate(this, this.onMatrixItemImageLoaded);
        product.addImagesLoadedEventHandler(handler);
    },

    onMatrixItemImageLoaded: function () {
        this.matrixProductsWithImagesPreloaded++;
        this.onMatrixImagesLoaded();
    },

    chooseMatrixItem: function (itemCode) {
        var matchFound = false;
        for (var ctr = 0; ctr < this.matrixProducts.length; ctr++) {
            var currentMatrixProduct = this.matrixProducts[ctr];
            if (currentMatrixProduct.getItemCode() == itemCode) {
                this.setSelectedMatrixProduct(currentMatrixProduct);
                matchFound = true;
            }
        }

        if (!matchFound) {
            this.selectedMatrixProduct = null;
        }
    },

    chooseAttributes: function (attributes) {
        var matchFound = false;
        for (var ctr = 0; ctr < this.matrixProducts.length; ctr++) {
            var currentMatrixProduct = this.matrixProducts[ctr];
            if (currentMatrixProduct.matches(attributes)) {
                this.setSelectedMatrixProduct(currentMatrixProduct);
                matchFound = true;
            }
        }

        if (!matchFound) {
            this.selectedMatrixProduct = null;
            if (typeof this.onMatrixItemAssignmentSuccessful === 'function') this.onMatrixItemAssignmentSuccessful(false);
            if (typeof this.onMatrixItemAssignmentSuccessfulForGiftRegistryOptions === 'function') this.onMatrixItemAssignmentSuccessfulForGiftRegistryOptions(false);
            if (typeof this.onMatrixItemAssignmentSuccessfulForPriceDrop === 'function') this.onMatrixItemAssignmentSuccessfulForPriceDrop(false);
            if (typeof this.onMatrixItemAssignmentSuccessfulForItemAvailability === 'function') this.onMatrixItemAssignmentSuccessfulForItemAvailability(false);
        }
    },

    getSelectedMatrixProduct: function () { return this.selectedMatrixProduct; },

    hasSelectedMatrixProduct: function () { return null != this.selectedMatrixProduct; },

    setSelectedMatrixProduct: function (selectedMatrixProduct) {
        this.selectedMatrixProduct = selectedMatrixProduct;
        this.ownAsSelf(selectedMatrixProduct);
    },

    ownAsSelf: function (other) {
        this.id = other.getId();
        this.itemCode = other.getItemCode();
        this.setRestrictedQuantities(other.getRestrictedQuantities());
        this.setHidePriceUntilCart(other.getHidePriceUntilCart());
        this.setShowBuyButton(other.getShowBuyButton());
        this.setIsCallToOrder(other.getIsCallToOrder());
        this.setImageZoomOption(other.getImageZoomOption());
        this.setMinimumOrderQuantity(other.getMinimumOrderQuantity());

        var unitMeassure = other.getUnitMeasures();
        this.setUnitMeasureIntrinsics(unitMeassure);
        this.setImageData(other.getImageData());
        this.setDescriptionData(other.getDescriptionData());
        this.setAttributes(other.getAttributes());

        this.doStorePickupLinkLoadingProcess(this.itemCode, unitMeassure[0].code);
        this.validateCallToOrderItem();

        this.onInterChange();
    },

    validateCallToOrderItem: function () {
        var pnlAddToCart = $(".AddToCartclass");
        var pnlCallToOrder = $("#divCallToOrderId");

        if (this.isCallToOrder) {
            // hide add-to-cart panel 
            pnlAddToCart.hide();

            // add call-to-order panel
            if (pnlCallToOrder.length == 0)
                pnlAddToCart.parent("div").append("<div id='divCallToOrderId' class='call-to-order'>" + ise.StringResource.getString('common.cs.20') + "</div>");
        }
        else {
            // show add-to-cart
            pnlAddToCart.show();

            // remove call-to-order panel
            if (pnlCallToOrder.length > 0)
                pnlCallToOrder.remove();
        }
    },

    doStorePickupLinkLoadingProcess: function(itemCode, unitMeasureCode) {
        if (typeof jqueryBasePlugin !== 'function') return;        
        var jqueryBasePluginTool = new jqueryBasePlugin();

        var param = new Object();
        param.itemCode = itemCode;
        param.unitMeasure = unitMeasureCode;

        var thisObject = this;
        jqueryBasePluginTool.ajaxRequest("ActionService.asmx/GetOverSizedItemShippingMethodToJson", param, function (response) {
            if (response.d && response.d != null && response.d != '') {
                var shippingMethod = jqueryBasePluginTool.ToJsonObject(response.d);
                if (shippingMethod.FreightChargeType != null && shippingMethod.FreightChargeType != '' && shippingMethod.FreightChargeType.toUpperCase() == "PICK UP") {
                    if (typeof thisObject.onMatrixItemAssignmentSuccessful === 'function') thisObject.onMatrixItemAssignmentSuccessful(true);
                    if (typeof thisObject.onMatrixItemAssignmentSuccessfulForGiftRegistryOptions === 'function') thisObject.onMatrixItemAssignmentSuccessfulForGiftRegistryOptions(false);
                    if (typeof thisObject.onMatrixItemAssignmentSuccessfulForPriceDrop === 'function') thisObject.onMatrixItemAssignmentSuccessfulForPriceDrop(false);
                    if (typeof thisObject.onMatrixItemAssignmentSuccessfulForItemAvailability === 'function') thisObject.onMatrixItemAssignmentSuccessfulForItemAvailability(false);
                }
                else {
                    if (typeof thisObject.onMatrixItemAssignmentSuccessful === 'function') thisObject.onMatrixItemAssignmentSuccessful(false);
                    if (typeof thisObject.onMatrixItemAssignmentSuccessfulForGiftRegistryOptions === 'function') thisObject.onMatrixItemAssignmentSuccessfulForGiftRegistryOptions(true);
                    if (typeof thisObject.onMatrixItemAssignmentSuccessfulForPriceDrop === 'function') thisObject.onMatrixItemAssignmentSuccessfulForPriceDrop(false);
                    if (typeof thisObject.onMatrixItemAssignmentSuccessfulForItemAvailability === 'function') thisObject.onMatrixItemAssignmentSuccessfulForItemAvailability(false);
                }
            }
            else {
                if (typeof thisObject.onMatrixItemAssignmentSuccessful === 'function') thisObject.onMatrixItemAssignmentSuccessful(true);
                if (typeof thisObject.onMatrixItemAssignmentSuccessfulForGiftRegistryOptions === 'function') thisObject.onMatrixItemAssignmentSuccessfulForGiftRegistryOptions(true);
                if (typeof thisObject.onMatrixItemAssignmentSuccessfulForPriceDrop === 'function') thisObject.onMatrixItemAssignmentSuccessfulForPriceDrop(true);
                if (typeof thisObject.onMatrixItemAssignmentSuccessfulForItemAvailability === 'function') thisObject.onMatrixItemAssignmentSuccessfulForItemAvailability(true);
            }
        })
    },

    getAttributes: function () { return this.attributes; },

    setAttributes: function (attributes) { this.attributes = attributes; },

    addInterChangeEventHandler: function (handler) { this.interChangeEventHandlers[this.interChangeEventHandlers.length] = handler; },

    onInterChange: function () {
        for (var ctr = 0; ctr < this.interChangeEventHandlers.length; ctr++) {
            var handler = this.interChangeEventHandlers[ctr];
            handler(this);
        }
    },

    getSwatchImage: function (id) {
        for (var ctr = 0; ctr < this.matrixProducts.length; ctr++) {
            var matrixProduct = this.matrixProducts[ctr];
            if (matrixProduct.getId() == id) {
                return matrixProduct.imageData.swatch;
            }
        }
    },

    toString: function () { return 'ise.Products.MatrixGroupProduct'; }
}

ise.Products.PriceControl = function(id, clientId) {
    this.id = id;
    this.ctrl = $getElement(clientId);
}
ise.Products.PriceControl.registerClass('ise.Products.PriceControl');
ise.Products.PriceControl.prototype = {
    setProduct: function (product) { this.setProductWithLabel(product, 'false'); },

    setProductWithLabel: function (product, showLabel) {
        if (product) {
            this.product = product;
            this.attachPriceChangedEventHandler();
            this.buildDisplayWithLabel(showLabel);
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },

    notify: function (product) {
        if (product.getId() == this.id) { this.setProduct(product); }
    },

    attachPriceChangedEventHandler: function () {
        if (this.product) {
            var handler = Function.createDelegate(this, this.onProductPriceChanged);
            this.product.addPriceChangedEventHandler(handler);
        }
    },

    clearDisplay: function () { this.ctrl.innerHTML = ""; },

    buildDisplay: function () { this.buildDisplayWithLabel('false'); },

    buildDisplayWithLabel: function (displayLabel) {
        if (this.product) {
            this.clearDisplay();
            if (!this.product.getHidePriceUntilCart()) {
                var pnlPrice = document.createElement('DIV');
                pnlPrice.id = 'pnlPrice_' + this.id;
                this.ctrl.appendChild(pnlPrice);

                var lblPriceCaption = document.createElement('SPAN');
                lblPriceCaption.id = 'lblPriceCaption_' + this.id;

                if (displayLabel == 'true') {
                    lblPriceCaption.innerHTML = ise.StringResource.getString('showproduct.aspx.33');
                    lblPriceCaption.innerHTML = lblPriceCaption.innerHTML + '&nbsp;';
                }

                pnlPrice.appendChild(lblPriceCaption);

                var lblPrice = document.createElement('SPAN');
                lblPrice.id = 'lblPrice_' + this.id;

                if (this.product.getHasDiscount() && !this.product.hasPromotionalPrice()) {
                    lblPrice.innerHTML = this.product.getOriginalSalePriceFormatted() + '&nbsp';
                }
                else {
                    lblPrice.innerHTML = this.product.getPriceFormatted() + '&nbsp';
                }

                pnlPrice.appendChild(lblPrice);
                // getting html components involved.
                var lblStockHint = $getElement('lblStockHint_' + this.id);
                var imgStockHint = $getElement('imgStockHint_' + this.id);

                // displays the Stock Hint if lblStockHint element is present.
                if (lblStockHint != null) {
                    this.product.setStockIndicator(this.id);
                }
                var path = window.location.pathname;
                var page = path.split("/").pop();
                var lblPrice_VAT = document.createElement('SPAN');
                lblPrice_VAT.id = 'lblPrice_VAT';
                if (page.match("p-") != null) {
                    lblPrice_VAT.innerHTML = '(Excl GST)';
                }
                if (this.product.getHasVat()) {
                    if (this.product.getVatSetting() == ise.Constants.VAT_SETTING_INCLUSIVE) {
                        lblPrice_VAT.innerHTML = ise.StringResource.getString('showproduct.aspx.38');
                    }
                    else {
                        lblPrice_VAT.innerHTML = ise.StringResource.getString('showproduct.aspx.37');
                    }
                }

                pnlPrice.appendChild(lblPrice_VAT);
                lblPrice_VAT.className = 'VATLabel';
                pnlPrice.className = "SalesPrice";

                if (this.product.hasPromotionalPrice()) {
                    var pnlPromotionalPrice = document.createElement('DIV');
                    pnlPromotionalPrice.id = 'pnlPromotionalPrice_' + this.id;
                    this.ctrl.appendChild(pnlPromotionalPrice);
					
					var pnlSaleBadge = document.createElement('DIV');
                    pnlSaleBadge.id = 'pnlSaleBadge_' + this.id;
					pnlSaleBadge.className = "SaleBadge";
					var productImage1 = document.getElementById('product-img-' + this.id);
                    if (productImage1 != undefined)
                        productImage1.appendChild(pnlSaleBadge);
					pnlSaleBadge.innerHTML = 'Sale';
					
					var pnlSaleBadge = document.createElement('DIV');
                    pnlSaleBadge.id = 'pnlSaleBadge_' + this.id;
					pnlSaleBadge.className = "SaleBadge";
					var productImage2 = document.getElementById('product-img2-' + this.id);
                    if (productImage2 != undefined)
                        productImage2.appendChild(pnlSaleBadge);
					pnlSaleBadge.innerHTML = 'Sale';
										
                    var lblPromotionalPriceCaption = document.createElement('SPAN');
                    lblPromotionalPriceCaption.id = 'lblPromotionalPriceCaption_' + this.id
                    lblPromotionalPriceCaption.innerHTML = ise.StringResource.getString('showproduct.aspx.34') + '&nbsp;';
                    pnlPromotionalPrice.appendChild(lblPromotionalPriceCaption);

                    var lblPromotionalPrice = document.createElement('SPAN');
                    lblPromotionalPrice.id = 'lblPromotionalPrice_' + this.id
                    lblPromotionalPrice.innerHTML = this.product.getPromotionalPriceFormatted() + '&nbsp';
                    pnlPromotionalPrice.appendChild(lblPromotionalPrice);

                    var lblPromotionalPrice_VAT = document.createElement('SPAN');
                    lblPromotionalPrice_VAT.id = 'lblPromotionalPrice_VAT'
                    if (this.product.getHasVat()) {
                        if (this.product.getVatSetting() == ise.Constants.VAT_SETTING_INCLUSIVE) {
                            lblPromotionalPrice_VAT.innerHTML = ise.StringResource.getString('showproduct.aspx.38');
                        }
                        else {
                            lblPromotionalPrice_VAT.innerHTML = ise.StringResource.getString('showproduct.aspx.37');
                        }
                    }
                    pnlPromotionalPrice.appendChild(lblPromotionalPrice_VAT);

                    pnlPromotionalPrice.className = 'PromotionalPrice';
                    pnlPrice.className = "SalesPriceOverridden";
                    lblPromotionalPrice_VAT.className = 'VATLabel';
                }

                if (this.product.getHasDiscount() && !this.product.hasPromotionalPrice()) {
                    var pnlDiscountedPrice = document.createElement('DIV');
                    pnlDiscountedPrice.id = 'pnlDiscountedPrice_' + this.id;
                    this.ctrl.appendChild(pnlDiscountedPrice);

                    var lblDsicountedPriceCaption = document.createElement('SPAN');
                    lblDsicountedPriceCaption.id = 'lblDsicountedPriceCaption_' + this.id
                    lblDsicountedPriceCaption.innerHTML = ise.StringResource.getString('showproduct.aspx.63') + '&nbsp;';
                    pnlDiscountedPrice.appendChild(lblDsicountedPriceCaption);

                    var lblDsicountePrice = document.createElement('SPAN');
                    lblDsicountePrice.id = 'lblDsicountePrice_' + this.id;
                    lblDsicountePrice.innerHTML = this.product.getPriceFormatted() + '&nbsp';
                    pnlDiscountedPrice.appendChild(lblDsicountePrice);

                    var lblDsicountedPrice_VAT = document.createElement('SPAN');
                    lblDsicountedPrice_VAT.id = 'lblDsicountedPrice_VAT'
                    if (this.product.getHasVat()) {
                        if (this.product.getVatSetting() == ise.Constants.VAT_SETTING_INCLUSIVE) {
                            lblDsicountedPrice_VAT.innerHTML = ise.StringResource.getString('showproduct.aspx.38');
                        }
                        else {
                            lblDsicountedPrice_VAT.innerHTML = ise.StringResource.getString('showproduct.aspx.37');
                        }
                    }
                    pnlDiscountedPrice.appendChild(lblDsicountedPrice_VAT);

                    pnlDiscountedPrice.className = 'DiscountedPrice';
                    pnlPrice.className = "SalesPriceOverridden";
                    lblDsicountedPrice_VAT.className = 'VATLabel';
                }

            }
        }
    },

    onProductPriceChanged: function (product) { this.buildDisplay(); }
}

ise.Products.UnitMeasureControl = function(id, clientId) {
    this.id = id;
    this.ctrl = $getElement(clientId);
    this.product = null;
}
ise.Products.UnitMeasureControl.registerClass('ise.Products.UnitMeasureControl');
ise.Products.UnitMeasureControl.prototype = {
    setProduct: function (product) {
        if(product) {
            this.product = product;
            this.buildDisplay();
            if(this.product.getItemType() == 'Matrix Group') {
                var handler = Function.createDelegate(this, this.onProductInterChanged);
                this.product.addInterChangeEventHandler(handler);
            }
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },
    
    notify : function(product) {
        if(product.getId() == this.id) { this.setProduct(product); }
    },
    
    onUnitMeasureChanged : function(sender) {
        if(this.product) {
            var selectedUnitMeasure = sender.options[sender.selectedIndex].value;
            this.product.setUnitMeasure(selectedUnitMeasure);
            this.product.setMinimumOrderQuantity(this.product.getMinimumOrderQuantity());
        }
    },
    
    onProductInterChanged : function() { this.buildDisplay(); },
    
    buildDisplay : function() {
        this.clearDisplay();
        
        var umCode = this.product.getUnitMeasure();
        var idx = 0;
        
        var unitMeasures = this.product.getUnitMeasures();
        if(unitMeasures.length > 1) {
            var label = document.createElement('LABEL');
            label.id = 'lblUnitMeasure_' + this.id;
			label.className = 'um-label';
            label.innerHTML = ise.StringResource.getString('showproduct.aspx.32') + '&nbsp;';
            this.ctrl.appendChild(label);
            
            var select = document.createElement('SELECT');
            select.id = 'UnitMeasureCode_' + this.id;
            select.name = 'UnitMeasureCode';
			select.className = 'form-control um-select';
            
            for(var ctr=0; ctr<unitMeasures.length; ctr++) {
                var current = unitMeasures[ctr];
                select.options.add(new Option(current.description, current.code));
                if(umCode == current.code) {
                    idx = ctr;
                }
            }
            
            this.ctrl.appendChild(select);
            select.selectedIndex = idx;
            var handler = Function.createDelegate(this, this.onUnitMeasureChanged);
            // we need to call our handler that accepts the drop down list as parameter
            // we therefore use anonymous method instead
            var onChangeHandler = function() {
                // pass the combobox as parameter
                handler(select);
            }
            $addHandler(select, 'change', onChangeHandler);
        }
        else {
            var input = document.createElement('INPUT');
            input.value = unitMeasures[0].code;
            input.type = 'hidden';
            input.id = 'UnitMeasureCode_' + this.id;
            input.name = 'UnitMeasureCode';
			input.className = 'form-control um-input';            
            this.ctrl.appendChild(input);
            
            var label = document.createElement('LABEL');
            label.id = 'lblUnitMeasure_' + this.id;
            label.innerHTML = ise.StringResource.getString('showproduct.aspx.32') + '&nbsp;' + unitMeasures[0].description;
            this.ctrl.appendChild(label);
        }
    },
    
    clearDisplay : function() { this.ctrl.innerHTML = ''; }
}

ise.Products.MatrixAttributeControl = function(id, attribute) {
    this.ctrl = $getElement(id);
    this.attribute = attribute;
    
    this.attributeChangedEventHandlers = new Array();
    
    if(this.ctrl) { this._attachAttributeChangedEventHandler(); }
}
ise.Products.MatrixAttributeControl.registerClass('ise.Products.MatrixAttributeControl');
ise.Products.MatrixAttributeControl.prototype = {
    _attachAttributeChangedEventHandler : function() {
        var handler = Function.createDelegate(this, this.onAttributeChanged);
        $addHandler(this.ctrl, 'change', handler);
    },
    
    onAttributeChanged : function() {
        var value = this.ctrl.options[this.ctrl.selectedIndex].value;
        for(var ctr=0; ctr< this.attributeChangedEventHandlers.length; ctr++) {
            var handler = this.attributeChangedEventHandlers[ctr];
            handler(value);
        }
    },
    
    addAttributeChangedEventHandler : function(handler) { this.attributeChangedEventHandlers[this.attributeChangedEventHandlers.length] = handler; },
    
    getAttribute : function() { return this.attribute; },
    
    getValue : function() {
        if(this.hasAttributeSelected()) {
            var value = this.ctrl.options[this.ctrl.selectedIndex].value;
            return value;
        }
        return ise.Constants.EMPTY_STRING;
    },
    
    setValue : function(value) {
        var idx = 0;
        for(var ctr=0;ctr<this.ctrl.options.length; ctr++) {
            var option = this.ctrl.options[ctr];
            if(option.value == value) {
                idx = ctr;
                break;
            }
        }
        this.ctrl.selectedIndex = idx;
    },
    
    hasAttributeSelected : function() { return this.ctrl.selectedIndex > 0; }
}

ise.Products.MatrixAttributeGroupControl = function(id) {
    this.id = id;
    
    this.attributeControls = new Array();
    this.product = null;
    
    this.pnlError = $getElement('pnlMatrixAttribute_Error_' + id);
    this.pnlSelectCaption = $getElement('pnlMatrixAttribute_SelectCaption_' + id);
    this.pnlStockHint = $getElement('pnlStockHint_' + id);

    this.attachFormHandler();
    this.previousAttributeCombination = new Array();
    this.attributeSelection = new Array();
    this.matrixAttributeSelectionType = null; // 1 - default, 2 - drilldown, 0 - custom
    this.isMatrixSelected = false;
}

ise.Products.MatrixAttributeGroupControl.registerClass('ise.Products.MatrixAttributeGroupControl');
ise.Products.MatrixAttributeGroupControl.prototype = {
    setProduct: function (product) {
        if (product) {
            this.product = product;
            if (this.product.getItemType() == 'Matrix Group') {
                var handler = Function.createDelegate(this, this.onProductInterChanged);
                this.product.addInterChangeEventHandler(handler);
            }
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },

    notify: function (product) {
        if (product.getId() == this.id) { this.setProduct(product); }
    },

    attachFormHandler: function () {
        var addToCartForm = ise.Products.AddToCartFormController.getForm(this.id);

        var handler = Function.createDelegate(this, this.onAddToCartFormValidating);
        var addToCartFormValidatingEventHandler = handler;
        if (addToCartForm) {
            addToCartForm.addAddToCartValidatingEventHandler(addToCartFormValidatingEventHandler);
        }
        else {
            var id = this.id;
            var observer = {
                notify: function (form) {
                    if (form.getId() == id) {
                        form.addAddToCartValidatingEventHandler(addToCartFormValidatingEventHandler);
                    }
                }

            }
            ise.Products.AddToCartFormController.addObserver(observer);
        }
    },

    onAddToCartFormValidating: function (e) {
        if (!this.ensureAllAttributesAreSelected()) {
            e.cancel = true;

            var appendComma = false;
            if (this.product.hasSelectedMatrixProduct()) {
                e.cancel = false;
                return;
            }
            else {
                this.pnlError.innerHTML = ise.StringResource.getString('showproduct.aspx.40') + ' ';
                this.pnlSelectCaption.style.display = 'none';
            }

            for (var ctr = 0; ctr < this.attributeControls.length; ctr++) {
                var ctrl = this.attributeControls[ctr];
                if (!ctrl.hasAttributeSelected()) {
                    this.pnlError.innerHTML += (appendComma ? ', ' : '') + ctrl.getAttribute();
                    appendComma = true;
                }
            }
        }
        else {
            if (!this.product.hasSelectedMatrixProduct()) {
                e.cancel = true;
                this.pnlError.innerHTML = ise.StringResource.getString('showproduct.aspx.39');
            }
        }
    },

    onProductInterChanged: function () {
        this.clearError();

        var attributes = this.product.getAttributes();
        var controls = this.attributeControls;
        for (var ctr = 0; ctr < attributes.length; ctr++) {
            var attribute = attributes[ctr];
            for (var ictr = 0; ictr < controls.length; ictr++) {
                var currentControl = controls[ictr];
                if (currentControl.getAttribute() == attribute.code) {
                    currentControl.setValue(attribute.value);
                }
            }
        }
    },

    clearError: function () { this.pnlError.innerHTML = ''; },

    registerAttributeControl: function (control) {
        // get parent of current control
        var parentControl = this.attributeControls[this.attributeControls.length - 1];
        if (parentControl != null) {
            control.ctrl.setAttribute("data-parent", parentControl.ctrl.id);
        }

        this.attributeControls[this.attributeControls.length] = control;

        var handler = Function.createDelegate(this, this.onAttributeChangedEventHandler);
        control.addAttributeChangedEventHandler(handler);

        if (this.isDrillDownSelectionType()) {
            if (!this.isMatrixSelected) {
                this.refreshAttributeControl();
                this.refreshAttributeControlOptions();
            }
            this.saveAttributeControlSelection(control.ctrl);
        }
    },

    onAttributeChangedEventHandler: function (selectedValue) {
        this.clearError();

        if (this.hasAtleastOneSelectedAttribute()) {
            var allAttributes = new Array();
            for (var ctr = 0; ctr < this.attributeControls.length; ctr++) {
                var ctrl = this.attributeControls[ctr];
                if (this.attributeControls[ctr].hasAttributeSelected()) {
                    var attribute = new ise.Products.MatrixAttribute(ctrl.getAttribute(), ctrl.getValue());
                    allAttributes.push(attribute);
                }
            }

            this.product.chooseAttributes(allAttributes);

            if (!this.product.hasSelectedMatrixProduct() && allAttributes.length == this.attributeControls.length) {
                this.pnlError.innerHTML = ise.StringResource.getString('showproduct.aspx.39');
                this.pnlSelectCaption.style.display = 'none';
                if (this.pnlStockHint) {
                    this.pnlStockHint.style.display = 'none';
                }
            }

            this.displaySummary(this.product.descriptionData);
        }
        else {
            this.pnlSelectCaption.style.display = '';
            if (this.pnlStockHint) {
                this.pnlStockHint.style.display = 'none';
            }
        }

        if (this.isDrillDownSelectionType()) {
            this.refreshAttributeControl();
            this.refreshAttributeControlOptions();
        }
    },

    displaySummary: function (descriptionData) {
        if (descriptionData == null || typeof descriptionData !== 'function') return;

        var divSummary = $getElement('divMatrixSummary');
        if (divSummary != null) {
            divSummary.innerHTML = this.product.descriptionData[0].Summary;
        }

        var divWebDescription = $getElement('divMatrixWebDescription');
        if (divWebDescription != null) {
            divWebDescription.innerHTML = this.product.descriptionData[0].WebDescription;
        }

        var divWarranty = $getElement('divMatrixWarranty');
        if (divWarranty != null) {
            divWarranty.innerHTML = this.product.descriptionData[0].Warranty;
        }
    },

    hasAtleastOneSelectedAttribute: function () {
        for (var ctr = 0; ctr < this.attributeControls.length; ctr++) {
            var ctrl = this.attributeControls[ctr];
            if (ctrl.hasAttributeSelected()) return true;
        }
        return false;
    },

    selectedAttributeCount: function () {
        var selecteAttribute = 0;
        for (var ctr = 0; ctr < this.attributeControls.length; ctr++) {
            if (this.attributeControls[ctr].hasAttributeSelected()) {
                selecteAttribute = selecteAttribute + 1;
            }
        }
        return selecteAttribute;
    },

    ensureAllAttributesAreSelected: function () {
        for (var ctr = 0; ctr < this.attributeControls.length; ctr++) {
            var ctrl = this.attributeControls[ctr];
            if (!ctrl.hasAttributeSelected()) {
                return false;
            }
        }
        return true;
    },

    refreshAttributeControl: function () {
        var controls = this.attributeControls;
        for (var i = 0; i < controls.length; i++) {
            var currentControl = controls[i].ctrl;
            var parentID = controls[i].ctrl.getAttribute("data-parent");
            if (parentID != null) {
                var parentControl = this.getAttributeControl(parentID);
                // check if parent attribute is not selected
                if (parentControl.selectedIndex == 0) {
                    currentControl.selectedIndex = 0;
                    currentControl.disabled = true;
                }
                else {
                    currentControl.disabled = false;
                }
                // check if parent attribute selection has been changed
                if (this.hasAttributeControlSelectionChanged(parentControl)) {
                    currentControl.selectedIndex = 0;
                    this.saveAttributeControlSelection(parentControl);
                }
            }
        }
    },

    refreshAttributeControlOptions: function () {
        var controls = this.attributeControls;
        var matrix = this.product.matrixProducts;
        for (var i = 0; i < controls.length; i++) {
            var control = controls[i];
            if (control.ctrl.disabled == false) {
                if (control.ctrl.selectedIndex != 0) {
                    matrix = this.filterMatrixByAttribute(matrix, control.attribute, control.ctrl.value);
                }
                else {
                    this.doAttributeOptionValidityCheck(matrix, control);
                }
            }
        }
    },

    saveAttributeControlSelection: function (control) {
        if (control.id == null) return;
        var properties = { ControlID : control.id, SelectedIndex : control.selectedIndex };
        var exists = false;
        for (var i = 0; i < this.attributeSelection.length; i++) {
            // just update values if existing
            if (this.attributeSelection[i].ControlID == properties.ControlID) {
                this.attributeSelection[i].SelectedIndex = properties.SelectedIndex;
                exists = true;
                break;
            }
        }
        if (!exists) { this.attributeSelection.push(properties); }
    },

    hasAttributeControlSelectionChanged: function (control) {
        var hasChanged = false;
        for (var i = 0; i < this.attributeSelection.length; i++) {
            if (this.attributeSelection[i].ControlID == control.id) {
                if (this.attributeSelection[i].SelectedIndex != control.selectedIndex) { hasChanged = true; break; }
            }
        }
        return hasChanged;
    },

    getAttributeControl: function (controlID) {
        var controls = this.attributeControls;
        for (var i = 0; i < controls.length; i++) {
            if (controls[i].ctrl.id == controlID) {
                return controls[i].ctrl;
            }
        }
        return null;
    },
    
    filterMatrixByAttribute: function (matrix, attributeCode, attributeValue) {
        var filtered = new Array();
        for (var i = 0; i < matrix.length; i++) {
            var attributes = matrix[i].attributes;
            var exists = false;
            for (var a = 0; a < attributes.length; a++) {
                if (attributes[a].code == attributeCode && attributes[a].value == attributeValue) { exists = true; break; }
            }
            if (exists) { filtered.push(matrix[i]); } // include in filtered items to be returned
        }
        return filtered;
    },

    doAttributeOptionValidityCheck: function (matrix, control) {
        var options = control.ctrl.options;
        for (i = 1; i < options.length; i++) {
            //options[i].disabled = false;
            options[i].style.display = "block"
            // disable option if no matching matrix found
            // note: hiding of disabled option is thru css
            var matrixMatch = this.filterMatrixByAttribute(matrix, control.attribute, options[i].value);
            if (matrixMatch.length == 0) {
                //options[i].disabled = true;
                options[i].style.display = "none"
            }
        }
    },

    setMatrixAttributeSelectionType: function (type) { this.matrixAttributeSelectionType = type; },

    isDrillDownSelectionType: function () { return (this.matrixAttributeSelectionType == 2 || this.matrixAttributeSelectionType == "2"); },

    setHasMatrixSelection: function (selected) { this.isMatrixSelected = (selected != null && selected != ""); }
}

ise.Products.ImageMultipleControl = function(id, index, src) {
    this.id = id;
    this.index = index;
    
    this.ctrl = $getElement(id);
    this.ctrl.src = src;
    
    this.attachClickEventHandler();
    this.attachHoverEventHandler();
    
    this.selectEventHandlers = new Array();
    this.hoverEventHandlers = new Array();
}
ise.Products.ImageMultipleControl.registerClass('ise.Products.ImageMultipleControl');
ise.Products.ImageMultipleControl.prototype = { 
    getIndex : function() { return this.index; },
    
    attachClickEventHandler : function() {
        var handler = Function.createDelegate(this, this.onClickEventHandler);
        $addHandler(this.ctrl, 'click', handler);
    },
    
    addSelectEventHandler : function(handler) { this.selectEventHandlers[this.selectEventHandlers.length] = handler; },
    
    attachHoverEventHandler : function() {
        var handler = Function.createDelegate(this, this.onHoverEventHandler);
        $addHandler(this.ctrl, 'mouseover', handler);
    },
    
    onClickEventHandler : function() {
        for(var ctr=0; ctr<this.selectEventHandlers.length; ctr++) {
            var handler = this.selectEventHandlers[ctr];
            handler(this);
        }
    },
    
    addHoverEventHandler : function(handler) { this.hoverEventHandlers[this.hoverEventHandlers.length] = handler; },
    
    onHoverEventHandler : function() {
        for(var ctr=0; ctr<this.hoverEventHandlers.length; ctr++) {
            var handler = this.hoverEventHandlers[ctr];
            handler(this);
        }
    },
    
    setImage : function(src) { this.ctrl.src = src; },
    
    show : function() { this.ctrl.style.display = ""; },
    
    hide : function() { this.ctrl.style.display = "none"; }
}

ise.Products.ImageSwatchControl = function(id, clientId, itemCode){
    this.id = id;
    this.itemCode = itemCode;
    
    this.ctrl = $getElement(clientId);
    
    this.attachClickEventHandler();
    this.selectEventHandlers = new Array();
}
ise.Products.ImageSwatchControl.registerClass('ise.Products.ImageSwatchControl');
ise.Products.ImageSwatchControl.prototype = { 
    getId : function() { return this.id; },
    
    getItemCode : function() { return this.itemCode; },
    
    attachClickEventHandler : function() {
        var handler = Function.createDelegate(this, this.onClickEventHandler);
        $addHandler(this.ctrl, 'click', handler);
    },
    
    addSelectEventHandler : function(handler) { this.selectEventHandlers[this.selectEventHandlers.length] = handler; },
    
    onClickEventHandler : function() {
        for(var ctr=0; ctr<this.selectEventHandlers.length; ctr++) {
            var handler = this.selectEventHandlers[ctr];
            handler(this);
        }
    },
    
    setImage : function(src) { this.ctrl.src = src; },
    
    show : function() { this.ctrl.style.display = ""; },
    
    hide : function() { this.ctrl.style.display = "none"; } 
}

ise.Products.LargeImageLinkControl = function(id) {
    this.id = id;
    this.ctrl = $getElement(id);
    
    this.attachClickEventHandler();
    this.selectEventHandlers = new Array();
}
ise.Products.LargeImageLinkControl.registerClass('ise.Products.LargeImageLinkControl');
ise.Products.LargeImageLinkControl.prototype = {
    attachClickEventHandler : function() {
        var handler = Function.createDelegate(this, this.onClickEventHandler);
        $addHandler(this.ctrl, 'click', handler);
    },
    
    addSelectEventHandler : function(handler) { this.selectEventHandlers[this.selectEventHandlers.length] = handler; },
    
    onClickEventHandler : function() {
        for(var ctr=0; ctr<this.selectEventHandlers.length; ctr++) {
            var handler = this.selectEventHandlers[ctr];
            handler(this);
        }
    },
    
    show : function() { this.ctrl.style.display = ""; },
    
    hide : function() { this.ctrl.style.display = "none"; }
}

ise.Products.ImageControl = function(id, clientId) {
    this.id = id;
    this.ctrl = $getElement(clientId);
    
    this.lnkLargeImage = null;
    this.multipleControls = new Array();
    this.swatchControls = new Array();
    this.product = null;
    
    this.multipleImageIndex = -1;
    
    this.useMicroImages = false;
    this.handleHover = false;
}
ise.Products.ImageControl.registerClass('ise.Products.ImageControl');
ise.Products.ImageControl.prototype = {
    setProduct: function (product) {
        if (product) {
            this.product = product;

            if (this.product.areImagesLoaded()) {
                this.arrangeDisplay();
            }
            else {
                var handler = Function.createDelegate(this, this.onProductImagesLoaded);
                this.product.addImagesLoadedEventHandler(handler);
            }

            if (this.product.getItemType() == 'Matrix Group') { this.attachInterChangeEventHandler(); }
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },

    notify: function (product) {
        if (product.getId() == this.id) { this.setProduct(product); }
    },

    arrangeDisplay: function () {
        if (this.product) {
            var src = this.product.getMediumImage().src;
            this.setImage(src);

            this.toggleLargeImageVisibility();
            this.arrangeMultipleControls();

            if (this.product.getItemType() == 'Matrix Group') {
                this.arrangeSwatchControls();
            }
        }
    },

    onProductImagesLoaded: function () { this.arrangeDisplay(); },

    setLargeImageControl: function (control) {
        if (control) {
            //this.lnkLargeImage = control;
            //var handler = Function.createDelegate(this, this.onLargeImageLinkSelected);
            //this.lnkLargeImage.addSelectEventHandler(handler);
            //this.toggleLargeImageVisibility();
            this.imageZoom(this.id, 0);
            this.multipleImageHover = false;
        }
    },

    setUseMicroImages: function (useMicro) { this.useMicroImages = useMicro; },

    setHandleHover: function (handle) { this.handleHover = handle; },

    attachInterChangeEventHandler: function () {
        var handler = Function.createDelegate(this, this.onProductInterChanged);
        this.product.addInterChangeEventHandler(handler);
    },

    refreshImage: function () {
        var src = this.product.getMediumImage().src;
        this.setImage(src);

        this.setCMSAttributes();

        this.multipleImageIndex = -1;
        this.imageZoom(this.id, 0);

        this.toggleLargeImageVisibility();
        this.arrangeMultipleControls();
    },

    onProductInterChanged: function () { this.refreshImage(); },

    setCMSAttributes: function() { 
        var productId = this.product.getId();
        var code = this.product.getItemCode();

        var counterAttr = "data-contentcounter";
        if ($(this.ctrl).attr(counterAttr) != null &&
            $(this.ctrl).attr(counterAttr) != '' &&
            $(this.ctrl).attr(counterAttr) != 'undefined')
        {
            $(this.ctrl).attr("data-contentcounter", productId);
        }

        var keyAttr = "data-contentkey";
        if ($(this.ctrl).attr(keyAttr) != null &&
            $(this.ctrl).attr(keyAttr) != '' &&
            $(this.ctrl).attr(keyAttr) != 'undefined') {
            $(this.ctrl).attr(keyAttr, code);
        }
    },

    registerMultipleControl: function (control) {
        this.multipleControls[this.multipleControls.length] = control;
        var handler = Function.createDelegate(this, this.onMultipleImageControlSelected);
        control.addSelectEventHandler(handler);

        if (this.handleHover) {
            control.addHoverEventHandler(handler);
        }
        this.arrangeMultipleControls();
    },

    toggleLargeImageVisibility: function () {
        if (this.lnkLargeImage && this.product) {
            var img = null;
            if (this.multipleImageIndex == -1) {
                img = this.product.getLargeImage();
            }
            else {
                img = this.product.getLargeImage(this.multipleImageIndex);
            }

            if (img && img.exists) {
                this.lnkLargeImage.show();
                var handler = Function.createDelegate(this, this.showLargeImage);
                this.ctrl.onclick = handler;
                this.ctrl.className = 'product_image';
            }
            else {
                this.lnkLargeImage.hide();
            }
        }
    },

    onLargeImageLinkSelected: function () { this.showLargeImage(); },

    showLargeImage: function () {
        var img = null;
        if (this.multipleImageIndex == -1) {
            img = this.product.getLargeImage();
        }
        else {
            img = this.product.getLargeImage(this.multipleImageIndex);
        }

        var url = 'popup.aspx?psrc=' + encodeURIComponent(img.src);
        var name = 'LargeImage';
        var resizable = img.resizable ? 'yes' : 'no';
        var params = 'toolbar=no,location=no,directories=no,status=no,menubar=no,scrollbars=' + resizable + ',resizable=' + resizable + ',copyhistory=no,width=' + img.size.width + ',height=' + img.size.height + 'left=0,top=0';
        window.open(url, name, params);
    },

    arrangeMultipleControls: function () {
        if (this.product) {
            var visibleimagecount = 0;
            var currentcontrol;
            for (var ctr = 0; ctr < this.multipleControls.length; ctr++) {
                var control = this.multipleControls[ctr];
                var img = this.product.getMediumImage(ctr);
                if (img && img.exists) {
                    // control has show function
                    control.show();
                    if (this.useMicroImages) {
                        var micro = this.product.getMediumImage(ctr);
                        control.setImage(micro.src);
                    }
                    visibleimagecount ++;
                    currentcontrol = control;
                }
                else {
                    // control has hide function
                    control.hide();
                }
            }
            if (visibleimagecount == 1) {
                currentcontrol.hide();
            } 
        }
    },

    onMultipleImageControlSelected: function (control) {
        var index = control.getIndex();
        this.multipleImageIndex = index;

        this.imageZoom(this.id, index);

        var src = this.product.getMediumImage(index).src;

        var altText = this.product.getMediumImage(index).Alt;
        var titleText = this.product.getMediumImage(index).Title;

        if (null == altText) { altText = ''; }
        if (null == titleText) { titleText = ''; }

        this.setImage(src);
        this.setImageAlt(altText);
        this.setImageTitle(titleText);

        this.toggleLargeImageVisibility();
    },

    imageZoom: function (id, index) {
        if (this.product == null) {
            return;
        }

        var zoomOption = this.product.getImageZoomOption();
        //check if zoomoption will not be used
        if (zoomOption == null) {
            return;
        }

        var link = $("#lnkLarge_" + id);
        //assign title to link with image title
        var imgTitle = window["imgTitleArray" + id];
        $("#imgProduct_" + id).attr("title", imgTitle[index])
        link.attr("title", imgTitle[index]);
        //check if product large image is not available
        if (this.product.getLargeImage(index) == null) {
            link.attr("class", "");
            return;
        }
        //asign href to link with large image path
        link.attr("href", this.product.getLargeImage(index).src);
        if (link.attr("href") == undefined) {
            return;
        } else {
            //check if large image path contains the following key: {nopicture}
            if (link.attr("href").indexOf("nopicture") > -1) {
                link.removeClass();
                link.attr("href", "");
                link.css("cursor", "default");
                link.click(function () { return false; });
                return;
            }
        }

        switch (zoomOption.toLowerCase()) {
            case 'lens zoom': //lens zoom
                link.attr("rel", "adjustX: 10, adjustY:-4" + this.getImageZoomLensSize());
                this.imageZoomCloudStyle();
                break;
            case 'lens blur': //lens blur
                link.attr("rel", "tint: '#FF9933',tintOpacity:0.5 ,smoothMove:5, adjustY:-4, adjustX:10" + this.getImageZoomLensSize());
                this.imageZoomCloudStyle();
                break;
            case 'inner zoom': //inner zoomOption
                link.attr("rel", "position: 'inside' , showTitle: false, adjustX:-4, adjustY:-4");
                this.imageZoomCloudStyle();
                break;
            case 'blur focus': //blur focus
                link.attr("rel", "softFocus: true, smoothMove:2, adjustX: 10, adjustY:-4" + this.getImageZoomLensSize());
                this.imageZoomCloudStyle();
                break;
            case 'zoom out': //zoom out
                this.imageZoomFancyStyle({
                    'overlayShow': false,
                    'transitionIn': 'elastic',
                    'transitionOut': 'elastic'
                });
                break;
            case 'popup': //popout
                this.imageZoomFancyStyle({
                    'titlePosition': 'inside',
                    'transitionIn': 'none',
                    'transitionOut': 'fade'
                    });
                break;
            case 'gallery': //gallery
                var imgCount = this.product.imageData.largeImages.length;
                if (this.multipleImageIndex > -1) { //image is hovered
                    for (var ctr = 0; ctr < imgCount; ctr++) {
                        $("#dummyImage_" + ctr).remove();
                    }

                    for (var ctr = 0; ctr < imgCount; ctr++) {
                        if (ctr <= index) {
                            if (index != ctr) {
                                $("<a rel='example_group' href='" + this.product.getLargeImage(ctr).src + "' id='dummyImage_" + ctr + "' title='" + imgTitle[index] + "'>" +
                                                            "<img style='display:none;' src='" + this.product.getMediumImage(ctr).src + "'/>" + "</a>").insertBefore('#lnkLarge_' + id);
                            }
                        }
                        else {
                            $('#pnlImage_' + id).append("<a rel='example_group' href='" + this.product.getLargeImage(ctr).src + "' id='dummyImage_" + ctr + "' title='" + imgTitle[index] + "'>" +
                                                            "<img style='display:none;' src='" + this.product.getMediumImage(ctr).src + "'/>" + "</a>");
                        }
                    }
                }
                else { //image is set
                    for (var ctr = 0; ctr < imgCount; ctr++) {
                        if (ctr != 0) {
                            $('#pnlImage_' + id).append("<a rel='example_group' href='" + this.product.getLargeImage(ctr).src + "' id='dummyImage_" + ctr + "' title='" + imgTitle[index] + "'>" +
                                                            "<img style='display:none;' src='" + this.product.getMediumImage(ctr).src + "'/>" + "</a>");
                        }
                    }
                }
                link.attr("rel", "example_group");
                $("a[rel=example_group]").fancybox({
                    'transitionIn': 'none',
                    'transitionOut': 'none',
                    'titlePosition': 'over',
                    'titleFormat': function (title, currentArray, currentIndex, currentOpts) {
                        return '<span id="fancybox-title-over">Image ' + (currentIndex + 1) + ' / ' + currentArray.length + '</span>';
                    }
                });
                break;
            default:
                this.imageZoomFancyStyle({
                    'titlePosition': 'inside',
                    'transitionIn': 'none',
                    'transitionOut': 'fade'
                });
                break;
        }
    },

    imageZoomCloudStyle: function () {
        $('.mousetrap').remove();
        $('.cloud-zoom').CloudZoom();
    },

    imageZoomFancyStyle: function (option) {
        if ($(".cloud-zoom").data("zoom") != null) {
            $(".cloud-zoom").data("zoom").destroy();
            $(".cloud-zoom").attr("rel", "");
        }
        $(".cloud-zoom").fancybox(option);
    },

    getImageZoomLensSize: function () {
        var imageZoomLensWidth = ise.Configuration.getConfigValue("ImageZoomLensWidth");
        var imageZoomLensHeight = ise.Configuration.getConfigValue("ImageZoomLensHeight");
        var lensZoomSize = '';

        if (imageZoomLensHeight > 0) {
            lensZoomSize += ",zoomHeight:" + imageZoomLensHeight;
        }
        if (imageZoomLensWidth > 0) {
            lensZoomSize += ",zoomWidth:" + imageZoomLensWidth;
        }
        return lensZoomSize;
    },

    registerSwatchControl: function (control) {
        this.swatchControls[this.swatchControls.length] = control;
        var handler = Function.createDelegate(this, this.onSwatchImageControlSelected);
        control.addSelectEventHandler(handler);
    },

    arrangeSwatchControls: function () {
        for (var ctr = 0; ctr < this.swatchControls.length; ctr++) {
            var swatchControl = this.swatchControls[ctr];
            var id = swatchControl.getId();
            var swatch = this.product.getSwatchImage(id);
            if (swatch && swatch.exists) {
                swatchControl.setImage(swatch.src);
                // SwatchControl has a show function
                swatchControl.show();
            }
            else {
                // SwatchControl has a hide function
                swatchControl.hide();
            }
        }
    },

    onSwatchImageControlSelected: function (control) {
        var itemCode = control.getItemCode();
        this.product.chooseMatrixItem(itemCode);
    },

    setImage: function (src) { this.ctrl.src = src; },
        setImageAlt: function (altText) {
        this.ctrl.alt = altText;
    },

    setImageTitle: function (titleText) { this.ctrl.title = titleText; }
}

var pnlShippingDate;
ise.Products.StockHintControl = function(id, clientId, inStockSrc, outOfStockSrc) {
    this.id = id;
    this.ctrl = $getElement(clientId);
    this.inStockSrc = inStockSrc;
    this.outOfStockSrc = outOfStockSrc;
            
    this.attributeControls = new Array();
    
    this.pnlSelectCaption = $getElement('pnlMatrixAttribute_SelectCaption_' + id);
    this.pnlStockHint = $getElement('pnlStockHint_' + id);
    this.pnlShippingDate = $getElement('pnlDisplayExpShipDate_' + id);
    this.lblStockHint = $getElement('lblStockHint_' + this.id);
    this.imgStockHint = $getElement('imgStockHint_' + this.id);

}
ise.Products.StockHintControl.registerClass('ise.Products.StockHintControl');
ise.Products.StockHintControl.prototype = {
    setProduct: function (product) {
        if (product) {
            this.product = product;
            this.arrangeDisplay();

            if (this.product.getItemType() == 'Matrix Group') {
                var handler = Function.createDelegate(this, this.onProductInterChanged);
                this.product.addInterChangeEventHandler(handler);
            }
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },

    notify: function (product) {
        if (product.getId() == this.id) { this.setProduct(product); }
    },

    onProductInterChanged: function () {
        this.arrangeDisplay();
    },

    arrangeDisplay: function () {
        if (this.product) {
            if (this.product.getItemType() == 'Matrix Group') {
                if (this.product.hasSelectedMatrixProduct()) {
                    this.pnlSelectCaption.style.display = 'none';
                    this.pnlStockHint.style.display = '';
                }
                else {
                    this.pnlSelectCaption.innerHTML = ise.StringResource.getString('showproduct.aspx.46') + '<br/><br/>';
                    this.pnlSelectCaption.style.display = '';
                    this.pnlStockHint.style.display = 'none';
                }
            }

        }
    },

    showInStock: function () { this.ctrl.src = this.inStockSrc; },

    showOutOfStock: function () { this.ctrl.src = this.outOfStockSrc; },

    show: function () { this.style.display = ""; },

    hide: function () { this.style.display = "none"; }
}

ise.Products.PricingLevelControl = function(id, clientId) {
    this.id = id;
    this.ctrl = $getElement('pnlPricingLevel_' + id);
    this.pnlInline = $getElement('pnlPricingLevelInline_' + id);
    this.pnlPopUp = $getElement('pnlPricingLevelPopUp_' + id);
    this.lnkPopUp = $getElement('lnkPricingLevelPopUp_' + id);
    
    this.product = null;
    this.showInline = true;
    this.backColor = '';
}
ise.Products.PricingLevelControl.registerClass('ise.Products.PricingLevelControl');
ise.Products.PricingLevelControl.prototype = {
    setProduct : function(product) {
        if(product) {
            this.product = product;
            this.buildDisplay();
            if(this.product.getItemType() == 'Matrix Group') {
                var handler = Function.createDelegate(this, this.onProductInterChanged);
                this.product.addInterChangeEventHandler(handler);
            }
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },
    
    notify : function(product) {
        if(product.getId() == this.id) { this.setProduct(product); }
    },
    
    onProductInterChanged : function() { this.buildDisplay(); },
    
    setShowInline : function(inline) { this.showInline = inline; },
    
    setBackColor : function(color) { this.backColor = color; },
    
    clearDisplay : function() {
        this.pnlInline.style.display = 'none';
        this.pnlPopUp.style.display = 'none';
    },
    
    buildDisplay : function() {
        this.clearDisplay();
        if(this.product && !this.product.hasPromotionalPrice()) {
            var handler = Function.createDelegate(this, this.arrangeDisplay);
            var itemCode = encodeURIComponent(this.product.getItemCode());
            var service = new ActionService();
            service.GetPricingLevel(itemCode, handler);
        }
    },
    
    arrangeDisplay : function(html) {
        if(html == '') {
            if(this.pnlInline) this.pnlInline.style.display = 'none';
            if(this.pnlPopUp) this.pnlPopUp.style.display = 'none';
        }
        else {
            if(this.showInline) {
                this.pnlInline.innerHTML = '<p><b>' + ise.StringResource.getString('showproduct.aspx.7') + '<br/>' + html + '<br/> </b></p>';
                this.pnlInline.style.display = '';
            }
            else {
                // tooltip.js
                new ToolTip(this.lnkPopUp.id, 'pricingLevel_ToolTip', html);
                this.pnlPopUp.style.display = '';
            }
        }
    }
}

ise.Products.QuantityControl = function(id, clientId, initialQuantity) {
    this.id = $getElement(id);
    this.ctrl = $getElement(clientId);
    this.initialQuantity = initialQuantity;
    
    this.product = null;
    this.getValueDelegate = null
}
ise.Products.QuantityControl.registerClass('ise.Products.QuantityControl');
ise.Products.QuantityControl.prototype = {
    getValue : function() {
        if(this.getValueDelegate) { return this.getValueDelegate(); }
        return 0;
    },
    
    setProduct : function(product) {
        if(product) {
            this.product = product;
            this.buildDisplay();
            if(this.product.getItemType() == 'Matrix Group') {
                var handler = Function.createDelegate(this, this.onProductInterChanged);
                this.product.addInterChangeEventHandler(handler);
            }
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },
    
    notify : function(product) {
        if(product.getId() == this.id) { this.setProduct(product); }
    },
    
    onProductInterChanged : function() { this.buildDisplay(); },
    
    buildDisplay : function() {
        this.clearDisplay();
        
        var label = document.createElement('LABEL');
        label.id = 'lblQuantity_' + this.id;
        label.innerHTML = ise.StringResource.getString('showproduct.aspx.31') + '&nbsp;';
        this.ctrl.appendChild(label);
            
        if(this.product.hasRestrictedQuantities()) {
            var restrictedQuantities = this.product.getRestrictedQuantities();
            var select = document.createElement('SELECT');
            select.id = 'Quantity_' + this.id;
            select.name = 'Quantity';
			select.className = 'form-control qty-select';
            
            for(var ctr=0; ctr<restrictedQuantities.length; ctr++) {
                var quantity = restrictedQuantities[ctr];
                select.options.add(new Option(quantity, quantity));
            }
            
            this.ctrl.appendChild(select);
            
            this.getValueDelegate = function(){ return select.options[select.selectedIndex].value; };
        }
        else {
            var input = document.createElement('INPUT');
            input.type = 'text';
            input.id = 'Quantity' + this.id;
            input.name = 'Quantity';
			input.className = 'form-control qty-input';
            input.size = 3;
            input.maxLength = 14;
            input.value = this.initialQuantity;
            this.ctrl.appendChild(input);
            
            this.getValueDelegate = function(){ return input.value; };
        }
    },
    
    clearDisplay : function() { this.ctrl.innerHTML = ''; }
}


ise.Products.AddToCartForm = function (id) {
    this.id = $getElement(id);
    this.pnlAddToCart = $getElement('pnlAddToCartForm_' + id);

    this.form = $getElement('AddToCartForm_' + id);
    var submitHandler = Function.createDelegate(this, this.onAddToCartClick);
    this.form.onsubmit = submitHandler;

    this.btnAddToCart = $getElement('AddToCart_' + id);
    var addToCartClickHandler = Function.createDelegate(this, this.onAddToCartClick);
    this.btnAddToCart.onclick = addToCartClickHandler;

    this.btnAddToWishList = $getElement('AddToWishList_' + id);
    if (this.btnAddToWishList) {
        var addToWishHandler = Function.createDelegate(this, this.onAddToWishListClick);
        this.btnAddToWishList.onclick = addToWishHandler;
    }

    //gift registry feature
    var str = ise.Configuration.getConfigValue("GiftRegistry.Enabled");
    if (str == 'true') {
        this.btnAddToRegistry = $getElement('addRegistryButton_' + id);
        this.btnAddToRegistryOption = $getElement('addOptionRegistryButton_' + id);

        if (this.btnAddToRegistry != undefined && this.btnAddToRegistryOption != undefined) {
            this.btnAddToRegistry.onclick = Function.createDelegate(this, this.onAddToGiftRegistryClick);
            this.btnAddToRegistryOption.onclick = Function.createDelegate(this, this.onAddToGiftRegistryOptionClick);
        }
    }

    this.ctrlGiftRegistryDropdown = null;
    this.ctrlQuantity = null;
    this.checkForFreeStock = false;
    this.product = null;

    this.addToCartValidatingEventHandlers = new Array();
}
ise.Products.AddToCartForm.registerClass('ise.Products.AddToCartForm');
ise.Products.AddToCartForm.prototype = {
    getId: function () { return this.id; },

    setProduct: function (product) {
        if (product) {
            this.product = product;
            this.toggleVisibility();
            if (this.product.getItemType() == 'Matrix Group') {
                var handler = Function.createDelegate(this, this.toggleVisibility);
                this.product.addInterChangeEventHandler(handler);
            }
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },

    toggleVisibility: function () {
        if (this.product.getShowBuyButton()) {
            this.pnlAddToCart.style.display = '';
        }
        else {
            this.pnlAddToCart.style.display = 'none';
        }
    },

    notify: function (product) {
        if (product.getId() == this.id) { this.setProduct(product); }
    },

    addAddToCartValidatingEventHandler: function (handler) { this.addToCartValidatingEventHandlers.push(handler); },

    onAddToCartValidating: function (cancelEventArgs) {
        for (var ctr = 0; ctr < this.addToCartValidatingEventHandlers.length; ctr++) {
            var cancelEventHandler = this.addToCartValidatingEventHandlers[ctr];
            cancelEventHandler(cancelEventArgs);
            if (cancelEventArgs.cancel) {
                return true;
            }
        }
        return false;
    },

    setCheckForFreeStock: function (check) { this.checkForFreeStock = check; },

    onAddToCartClick: function () {
        if (this.validate()) {
            $getElement('IsWishList_' + this.id).value = 0;
            return this.doSubmit();
        }
        return false;
    },

    onAddToWishListClick: function () {
        if (this.validate()) {
            $getElement('IsWishList_' + this.id).value = 1;
            return this.doSubmit();
        } 
        return false;
    },

    onAddToGiftRegistryClick: function () {
        $('#IsAddToGiftRegistry_' + this.id).val(1);
        if (this.validate()) {
            return this.doSubmit();
        }
        return false;
    },

    onAddToGiftRegistryOptionClick: function () {
        $('#IsAddToGiftRegistryOption_' + this.id).val(1);
        if (this.validate()) {
            return this.doSubmit();
        }
        return false;
    },

    setQuantityControl: function (control) { this.ctrlQuantity = control; },

    getQuantityControl: function () { return this.ctrlQuantity; },

    setGiftRegistryDropdownControl: function (control) { this.ctrlGiftRegistryDropdown = control; },

    validate: function () {
        //if (null == this.product) {
        //    alert(ise.StringResource.getString('showproduct.aspx.38'));
        //    return false;
        //}
        // check for other handlers
        var cancelEventArgs = { cancel: false }
        this.onAddToCartValidating(cancelEventArgs);
        if (cancelEventArgs.cancel) {
            return false;
        }

        if (this.product.getItemType() == 'Matrix Group' && !this.product.hasSelectedMatrixProduct()) {
            alert(ise.StringResource.getString('showproduct.aspx.29'));
            return false;
        }

        var quantity = this.ctrlQuantity.getValue();
        if (quantity.length > 0 && quantity.charAt(0) == this.product.getQuantityDecimalSeparator()) {
            quantity = this.product.getQuantityDecimalZero() + quantity;
        }

        var quantityRegEx = this.product.getQuantityRegEx();
        if (!new RegExp(quantityRegEx).test(quantity)) {
            alert(ise.StringResource.getString('common.cs.22'));
            return false;
        }

        if (quantity == 0) {
            if ($('#IsAddToGiftRegistry_' + this.id).val() == 1) {
                alert(ise.StringResource.getString('editgiftregistry.error.6'));
                return false;
            }

            if ($('#IsAddToGiftRegistryOption_' + this.id).val() == 1) {
                alert(ise.StringResource.getString('editgiftregistry.error.6'));
                return false;
            }

            alert(ise.StringResource.getString('common.cs.24'));
            return false;
        }

        if (this.product.getItemType() == "Kit") { this.product.persistComposition(); }

        var str = ise.Configuration.getConfigValue("GiftRegistry.Enabled");
        if (str == 'true') {
            if ($('#IsAddToGiftRegistry_' + this.id).val() == 1 || $('#IsAddToGiftRegistryOption_' + this.id).val() == 1) {
                if (this.ctrlGiftRegistryDropdown.value == 0) {
                    alert(ise.StringResource.getString('editgiftregistry.error.5'));
                    $('#IsAddToGiftRegistryOption_' + this.id).val(0);
                    $('#IsAddToGiftRegistry_' + this.id).val(0);
                    return false;
                }
                return true;
            }
        }

        var minimumQuantity = (this.product.getMinimumOrderQuantity() / this.product.getUnitMeasureQuantity()).toFixed(this.product.getNumberOfDigitsAfterDecimal()).toString();
        var allowedMinimumQuantity = (new RegExp(this.product.getQuantityRegEx()).test(minimumQuantity)) ? Number(minimumQuantity) : Math.ceil(minimumQuantity);

        if (quantity < Number(allowedMinimumQuantity.toString().replace(/[^\d\.\-\ ]/g, ''))) {
            alert(ise.StringResource.getString('showproduct.aspx.36') + allowedMinimumQuantity);
            return false;
        }

        if (this.checkForFreeStock) {
            if (this.product.getItemType() == 'Stock' || this.product.getItemType() == 'Matrix Group' || this.product.getItemType() == 'Matrix Item' || this.product.getItemType() == 'Assembly') {
                if (this.product.getFreeStock() <= 0) {
                    alert(ise.StringResource.getString('showproduct.aspx.30'));
                    return false;
                }

                if (this.product.getFreeStock() < quantity) {
                    alert(ise.StringResource.getString('showproduct.aspx.42') + '   ' + this.product.getFreeStock());
                    return false;
                }
            }
            else if (this.product.getItemType() == "Kit") {
                var allHasStock = true;
                for (var ctr = 0; ctr < this.product.groups.length; ctr++) {
                    if (allHasStock) {
                        var group = this.product.groups[ctr];
                        var items = group.getSelectedItems();
                        for (var ictr = 0; ictr < items.length; ictr++) {
                            var item = items[ictr];
                            if (item &&
                                (item.getItemType() == 'Stock' || item.getItemType() == 'Matrix Item' || item.getItemType() == 'Assembly')) {
                                if (item.getFreeStock() < quantity) {
                                    allHasStock = false;
                                    break;
                                }
                            }
                        }
                    }
                }

                if (!allHasStock) {
                    alert(ise.StringResource.getString('showproduct.aspx.43'));
                    return false;
                }
            }
        }
        return true;
    },

    doSubmit: function () {
        if (this.product.getItemType() == 'Matrix Group' && this.product.hasSelectedMatrixProduct()) {
            $getElement('ProductID_' + this.id).value = this.product.getId();
        }
        this.form.submit();
        return false;
    }
}

ise.Products.AddToCartFormController = {
    initialize : function() {
        this.forms = new Array();
        this.observers = new Array();
    },
    
    registerForm : function(form) {
        this.forms[form.getId()] = form;
        this.notifyObservers(form);
    },
    
    getForm : function(id) { return this.forms[id]; },
    
    addObserver : function(observer) { this.observers.push(observer); },
    
    notifyObservers : function(form) {
        for(var ctr=0; ctr<this.observers.length; ctr++) {
            var observer = this.observers[ctr];
            observer.notify(form);
        }
    }
}
ise.Products.AddToCartFormController.initialize();

ise.Products.LoyaltyPointsControl = function (id, clientID, purchaseMultiplier, price) {
    this.id = id;
    this.ctrl = $getElement(clientID);
    this.purchaseMultiplier = purchaseMultiplier;
    this.itemPrice = price;
}
ise.Products.LoyaltyPointsControl.registerClass('ise.Products.LoyaltyPointsControl');
ise.Products.LoyaltyPointsControl.prototype = {
    setProduct: function (product) {
        if (product) {
            this.product = product;
            this.attachPriceChangedEventHandler();
            this.buildDisplay();
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },
    notify: function (product) {
        if (product.getId() == this.id) { this.setProduct(product); }
    },
    buildDisplay: function () {
        if (this.product) {
            if (!this.product.isDontEarnPoints) {
                if (this.product.currentUnitMeasure != null) {
                    var price = this.product.currentUnitMeasure.price;
                    //  use promoprice if with promotional pricing...
                    if (this.product.currentUnitMeasure.hasPromotionalPrice) {
                        price = this.product.currentUnitMeasure.promotionalPrice;
                    }
                    
                    if (this.product.itemType == "Kit" && price == 0) {
                        price = this.itemPrice;
                    }

                    var points = price * this.purchaseMultiplier;
                    if (points > 0) {
                        var pnlLoyaltyPoints = this.ctrl;
                        var display = ise.CurrencyFormatter.formatToNumber(points, 0);
                        $(pnlLoyaltyPoints).find(".points").text(display);
                        $(pnlLoyaltyPoints).show();
                    }
                }
            }
        }
    },
    attachPriceChangedEventHandler: function () {
        if (this.product) {
            var handler = Function.createDelegate(this, this.onProductPriceChanged)
            this.product.addPriceChangedEventHandler(handler);
        }
    },
    onProductPriceChanged: function () { this.buildDisplay(); }
}


function ShowProductNotifyPriceDropPopUp(notificationCode, buttonID, itemcode, itemType, priceDropString) {
    SavePop(notificationCode, itemcode, itemType);
    $("#notifyPriceDrop_" + buttonID).attr('disabled', 'disabled');
    $("#notifyPriceDrop_" + buttonID).val(priceDropString);
}

function ShowProductOnItemAvailPopUp(notificationCode, buttonID, itemcode, itemType, notifyAvailMessagePrompt) {
    SavePop(notificationCode, itemcode, itemType);
    $("#notifyOnItemAvail_" + buttonID).attr('disabled', 'disabled');
    $("#notifyOnItemAvail_" + buttonID).val(notifyAvailMessagePrompt);
}

function SavePop(notificationCode, itemcode, itemType) {
    window.open('savenotification.aspx?NotificationType=' + notificationCode + 
                '&itemCode=' + itemcode +
                '&itemType=' + itemType +
                '', 'scrollbars=no,menubar=no,height=1,width=1,resizable=yes,toolbar=no,location=no,status=no');
}

function InitAddToCartFormScript(jSONAddToCartParamDTO) {
    var paramObject = $.parseJSON(jSONAddToCartParamDTO);

    ise.StringResource.registerString('showproduct.aspx.29', paramObject.AttributeNotAvailableText);
    ise.StringResource.registerString('showproduct.aspx.30', paramObject.ProductNoEnuoughStockText);
    ise.StringResource.registerString('showproduct.aspx.31', paramObject.QuantityText);
    ise.StringResource.registerString('showproduct.aspx.32', paramObject.UnitMeasureText);
    ise.StringResource.registerString('showproduct.aspx.36', paramObject.OrderLessThanText);
    ise.StringResource.registerString('showproduct.aspx.42', paramObject.NoEnoughStockText);
    ise.StringResource.registerString('showproduct.aspx.43', paramObject.SelectedItemNoEnoughStockText);
    ise.StringResource.registerString('showproduct.aspx.46', paramObject.NotificationAvailabilityText);
    ise.StringResource.registerString('common.cs.22', paramObject.EnterNoQuantityText);
    ise.StringResource.registerString('common.cs.24', paramObject.SpecifyQuantityText);

    var product = ise.Products.ProductController.getProduct(paramObject.ItemCounter);
    var frm = new ise.Products.AddToCartForm(paramObject.ItemCounter);
    frm.setProduct(product);
    ise.Products.AddToCartFormController.registerForm(frm);
    frm.setCheckForFreeStock(paramObject.IgnoreStockLevel);

    if (paramObject.ItemTypeIsKitAndWeAreInEditMode) {
        // make ready our delegate method
        var delResetUnitMeasure = function (p) {
            p.setUnitMeasure(paramObject.UnitMeasureCode);
            p.onCompositionChanged();
        };

        if (product) {
            delResetUnitMeasure(product);
        } else {
            var umObserver = {
                notify: function (product) {
                    if (product.getId() == paramObject.ItemCounter) {
                        delResetUnitMeasure(product);
                    }
                }
            }
            ise.Products.ProductController.addObserver(umObserver);
        }
    }

    var qControl = new ise.Products.QuantityControl(paramObject.ItemCounter, 'ctrlQuantity_' + paramObject.ItemCounter, paramObject.InitialQuantity);
    qControl.setProduct(product);
    frm.setQuantityControl(qControl);

    frm.setGiftRegistryDropdownControl($getElement('giftregistryOptions_' + paramObject.ItemCounter));

    if (!paramObject.HideUnitMeasure) {
        var umControl = new ise.Products.UnitMeasureControl(paramObject.ItemCounter, 'ctrlUnitMeasure_' + paramObject.ItemCounter);
        umControl.setProduct(product);
    }
}

ise.Products.SKUControl = function (id, clientId) {
    this.id = id;
    this.ctrl = $getElement(clientId);
    this.product = null;
}
ise.Products.SKUControl.registerClass('ise.Products.SKUControl');
ise.Products.SKUControl.prototype = {
    setProduct: function (product) {
        if (product) {
            this.product = product;
            this.buildDisplay();
            this.attachSKUChangedEventHandler();
            if (this.product.getItemType() == 'Matrix Group') {
                var handler = Function.createDelegate(this, this.onProductInterChanged);
                this.product.addInterChangeEventHandler(handler);
            }
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },

    notify: function (product) {
        if (product.getId() == this.id) { this.setProduct(product); }
    },

    onProductInterChanged: function () { this.buildDisplay(); },

    attachSKUChangedEventHandler: function () {
        if (this.product) {
            var handler = Function.createDelegate(this, this.onSKUChanged);
            this.product.addSKUChangedEventHandler(handler);
        }
    },

    buildDisplay: function () {
        this.clearDisplay();
        if (this.product.getUPCCode()) {
            var pnlSKU = document.createElement('DIV');
            pnlSKU.id = 'pnlSKU_' + this.id;
            this.ctrl.appendChild(pnlSKU);

            var lblSKUCaption = document.createElement('SPAN');
            lblSKUCaption.id = 'lblSKUCaption_' + this.id;
            lblSKUCaption.innerHTML = ise.StringResource.getString('showproduct.aspx.78') + '&nbsp;';
            pnlSKU.appendChild(lblSKUCaption);

            var lblSKU = document.createElement('SPAN');
            lblSKU.id = 'lblSKU_' + this.id;
            lblSKU.innerHTML = this.product.getUPCCode();
            pnlSKU.appendChild(lblSKU);
        }
    },

    clearDisplay: function () { this.ctrl.innerHTML = ''; },

    onSKUChanged: function (product) { this.buildDisplay(); }
}

ise.Products.NotifyPriceDropControl = function (id, clientId, hasSubscription) {
    this.id = id;
    this.ctrl = $getElement(clientId);
    this.product = null;
    this.isSubscribe = hasSubscription;
}
ise.Products.NotifyPriceDropControl.registerClass('ise.Products.NotifyPriceDropControl');
ise.Products.NotifyPriceDropControl.prototype = {
    setProduct: function (product) {
        if (product) {
            this.product = product;
            this.attachPriceChangedEventHandler();
            this.buildDisplay();
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },

    notify: function (product) {
        if (product.GetId() == this.id) { this.setProduct(product); }
    },

    buildDisplay: function () {
        this.clearDisplay();
        if (this.product)
        {
            if (this.product.getPromotionalPrice() == 0)
            {
                var notifyPriceDropBtn = document.createElement('INPUT');
                notifyPriceDropBtn.type = 'submit';
                notifyPriceDropBtn.id = "notifyPriceDrop_" + this.product.id;
                notifyPriceDropBtn.name = "notifyPriceDrop_" + this.product.id;

                if (this.product.getItemType() == 'Matrix Group' && this.product.hasSelectedMatrixProduct()) {
                    this.isSubscribe = CheckProductNotificationSubscription(1, this.product.itemCode);
                }

                if (!this.isSubscribe) {
                    notifyPriceDropBtn.value = ise.StringResource.getString("AppConfig.NotifyOnPriceDropButtonPrompt");

                    var thisObject = this;
                    notifyPriceDropBtn.addEventListener('click', function () {
                        ShowProductNotifyPriceDropPopUp(1, thisObject.product.id, thisObject.product.itemCode, thisObject.product.itemType, ise.StringResource.getString("AppConfig.NotifyOnPriceDropMessagePrompt"));
                    });
                    this.ctrl.appendChild(notifyPriceDropBtn);
                }
                else {
                    notifyPriceDropBtn.disabled = true;
                    notifyPriceDropBtn.value = ise.StringResource.getString("AppConfig.NotifyOnPriceDropMessagePrompt");
                    this.ctrl.appendChild(notifyPriceDropBtn);
                }
            }
        }
    },

    clearDisplay: function () {this.ctrl.innerHTML = ''; },

    attachPriceChangedEventHandler: function () {
        if (this.product) {
            var handler = Function.createDelegate(this, this.onProductPriceChanged)
            this.product.addPriceChangedEventHandler(handler);
        }
    },

    onProductPriceChanged: function () { this.buildDisplay(); }
}

ise.Products.NotifyOnItemAvailControl = function (id, clientId, hasSubscription) {
    this.id = id;
    this.ctrl = $getElement(clientId);
    this.product = null;
    this.isSubscribe = hasSubscription;
}
ise.Products.NotifyOnItemAvailControl.registerClass('ise.Products.NotifyOnItemAvailControl');
ise.Products.NotifyOnItemAvailControl.prototype = {
    setProduct: function (product) {
        if (product) {
            this.product = product;
            this.buildDisplay();
            if (this.product.getItemType() == 'Matrix Group') {
                var handler = Function.createDelegate(this, this.onProductInterChanged);
                this.product.addInterChangeEventHandler(handler);
            }
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },

    notify: function (product) {
        if (product.GetId() == this.id) { this.setProduct(product); }
    },

    buildDisplay: function () {
        this.clearDisplay();
        if (this.product) {
            if (this.product.getFreeStock() <= 0)
            {
                var notifyOnItemAvailBtn = document.createElement('INPUT');
                notifyOnItemAvailBtn.type = 'submit';
                notifyOnItemAvailBtn.id = "notifyOnItemAvail_" + this.product.id;
                notifyOnItemAvailBtn.name = "notifyOnItemAvail_" + this.product.id;

                if (this.product.getItemType() == 'Matrix Group' && this.product.hasSelectedMatrixProduct()) {
                    this.isSubscribe = CheckProductNotificationSubscription(0, this.product.itemCode);
                }

                if (!this.isSubscribe) {
                    notifyOnItemAvailBtn.value = ise.StringResource.getString("AppConfig.NotifyOnItemAvailButtonPrompt");

                    var thisObject = this;
                    notifyOnItemAvailBtn.addEventListener('click', function () {
                        ShowProductOnItemAvailPopUp(0, thisObject.product.id, thisObject.product.itemCode, thisObject.product.itemType, ise.StringResource.getString("AppConfig.NotifyOnItemAvailMessagePrompt"));
                    });
                    this.ctrl.appendChild(notifyOnItemAvailBtn);
                }
                else {
                    notifyOnItemAvailBtn.disabled = true;
                    notifyOnItemAvailBtn.value = ise.StringResource.getString("AppConfig.NotifyOnItemAvailMessagePrompt");
                    this.ctrl.appendChild(notifyOnItemAvailBtn);
                }
            }
        }
    },

    clearDisplay: function () { this.ctrl.innerHTML = ''; },

    onProductInterChanged: function () { this.buildDisplay(); },
}

function CheckProductNotificationSubscription(notificationType, itemCode) {
    var param = new Object();
    param.notificationType = notificationType;
    param.itemCode = itemCode;
    var isSubscribed = false;

    $.ajax({
        type: "POST",
        url: "ActionService.asmx/CheckProductNotificationSubscription",
        data: JSON.stringify(param),
        contentType: "application/json; charset=utf-8",
        dataType: "json",
        async: false,
        success: function (result) {
            isSubscribed = result.d;
        }
    });
    return isSubscribed;
}
/// <reference path="core.js" />
/// <reference path="base_ajax.js" />

ise.Products.KitProductItem = function(id, itemCode, itemType, name, selected) {
    ise.Products.KitProductItem.initializeBase(this, [id, itemCode, itemType]);
        
    this.name = name;
    this.deltaPrice = 0;
    this.selected = selected;
    
    this.selectedChangedEventHandlers = new Array();
    this.deltaPriceChangedEventHandlers = new Array();

    this.imageData = "";
}
ise.Products.KitProductItem.registerClass('ise.Products.KitProductItem', ise.Products.Product);
ise.Products.KitProductItem.prototype = {
    getName : function() {
        return this.name;
    },
    
    compareWith : function(other) {
        var delta = 0;
        if(other == this) {
            delta = 0;
        }
        else {
            delta = this.getPrice() - other.getPrice();
        }
        this.setDeltaPrice(delta);
    },
    
    computeDelta : function() {
        var delta = this.getPrice();
        this.setDeltaPrice(delta);
    },
    
    setDeltaPrice: function (delta) {
        this.deltaPrice = delta;
        this.onDeltaPriceChanged();
    },
    
    getDeltaPrice : function() { return this.deltaPrice; },
    
    getIsSelected : function() {
        return this.selected;
        this.onSelectedChanged();
    },
    
    setIsSelected : function(selected, invoker) {
        this.selected = selected;
        this.onSelectedChanged(invoker);
        return this.selected;
    },
    
    addSelectedChangedEventHandler : function(handler) { this.selectedChangedEventHandlers.push(handler); },
    
    addDeltaPriceChangedEventHandler : function(handler) { this.deltaPriceChangedEventHandlers.push(handler); },
    
    onSelectedChanged : function(invoker) {
        for(var ctr=0; ctr<this.selectedChangedEventHandlers.length; ctr++) {
            var handler = this.selectedChangedEventHandlers[ctr];
            handler(this, invoker);
        }
    },
    
    onDeltaPriceChanged : function() {
        for(var ctr=0; ctr<this.deltaPriceChangedEventHandlers.length; ctr++) {
            var handler = this.deltaPriceChangedEventHandlers[ctr];
            handler(this);
        }
    },

    setImageData: function (data) {
        this.imageData = data;
    },

    getIconImage: function () {
        return this.imageData.icon;
    }
}

ise.Products.KitProductItemGroup = function (id, groupCode, currencySymbol) {
    this.id = id;
    this.code = groupCode;
    this.items = new Array();
    
    this.selectionChangedEventHandlers = new Array()
    
    // virtual methods
    this.afterKitItemRegisteredDelegate = null;
    this.chooseItemsDelegate = null;
    this.inspectDelegate = this.baseInspect;

    this.currencySymbol = currencySymbol;
}
ise.Products.KitProductItemGroup.registerClass('ise.Products.KitProductItemGroup');
ise.Products.KitProductItemGroup.prototype = {
    getId : function() { return this.id; },
    
    getGroupCode : function() { return this.code; },
    
    getSelectedItems : function() {
        var selectedItems = new Array();        
        for(var ctr=0; ctr<this.items.length; ctr++) {
            var current = this.items[ctr];
            if(current.getIsSelected()) {
                selectedItems.push(current);
            }
        }
        return selectedItems;
    },
    
    registerKitItem : function(kitItem) {
        if(kitItem) {
            this.items.push(kitItem);
            var handler = Function.createDelegate(this, this.kitItemSelectedChangedEventHandler);
            kitItem.addSelectedChangedEventHandler(handler);
            if(this.afterKitItemRegisteredDelegate) {
                this.afterKitItemRegisteredDelegate(kitItem);
            }
        }
    },
    
    inspect : function() {
        if(this.inspectDelegate) {
            this.inspectDelegate();
        }
    },
    
    kitItemSelectedChangedEventHandler : function(item, invoker) {
        if(invoker && this == invoker) {
            return;
        }
        
        if(this.chooseItemsDelegate) {
            this.chooseItemsDelegate(item);
        }
        
        this.onSelectionChanged();
    },
    
    addSelectionChangedEventHandler : function(handler) { this.selectionChangedEventHandlers.push(handler); },
    
    onSelectionChanged : function() {
        for(var ctr=0; ctr<this.selectionChangedEventHandlers.length; ctr++) {
            var handler = this.selectionChangedEventHandlers[ctr];
            handler(this);
        }
    },

    getCurrencySymbol: function () { return this.currencySymbol; }
}

ise.Products.KitProductItemRequiredGroup = function (id, groupCode, currencySymbol) {
    ise.Products.KitProductItemRequiredGroup.initializeBase(this, [id, groupCode, currencySymbol]);
    
    var handler = Function.createDelegate(this, this.chooseItems);
    this.chooseItemsDelegate = handler;
    this.inspectDelegate = handler; 
}
ise.Products.KitProductItemRequiredGroup.registerClass('ise.Products.KitProductItemRequiredGroup', ise.Products.KitProductItemGroup);
ise.Products.KitProductItemRequiredGroup.prototype = {
    chooseItems : function(selectedItem) {
        if (arguments.length == 0) {
            selectedItem = this.getSelectedItems()[0];
        }
        
        for(var ctr=0; ctr<this.items.length; ctr++) {
            var current = this.items[ctr];
            if(current != selectedItem) {
                current.setIsSelected(false, this);
            }
            
            current.compareWith(selectedItem);
        }
    }
}

ise.Products.KitProductItemMultiSelectGroup = function (id, groupCode, currencySymbol) {
    ise.Products.KitProductItemMultiSelectGroup.initializeBase(this, [id, groupCode, currencySymbol]);    
    
    this.chooseItemsDelegate = Function.createDelegate(this, this.chooseItems); 
    this.inspectDelegate = Function.createDelegate(this, this.displayDefault); 
}
ise.Products.KitProductItemMultiSelectGroup.registerClass('ise.Products.KitProductItemMultiSelectGroup', ise.Products.KitProductItemGroup);
ise.Products.KitProductItemMultiSelectGroup.prototype = {
    displayDefault : function() {
        for(var ctr=0; ctr<this.items.length; ctr++) {
            var current = this.items[ctr];
            current.computeDelta();
        }
    },
    
    chooseItems : function(selectedItem) {
        if(arguments.length == 0) {
            selectedItem = this.getSelectedItems()[0];
        }
        
        if(!selectedItem.getIsSelected()) {
            var hasOtherSelected = false;
            
            for(var ctr=0; ctr<this.items.length; ctr++) {
                var current = this.items[ctr];
                if(current != selectedItem) {
                    if(current.getIsSelected()) {
                        hasOtherSelected = true;
                        break;
                    }
                }
            }
            
            if(!hasOtherSelected) {
                selectedItem.setIsSelected(true, this);
            }
        }
        selectedItem.computeDelta();
    }
}

ise.Products.KitProductItemOptionalGroup = function (id, groupCode, currencySymbol) {
    ise.Products.KitProductItemOptionalGroup.initializeBase(this, [id, groupCode, currencySymbol]);
    
    this.chooseItemsDelegate = Function.createDelegate(this, this.chooseItems);
    this.inspectDelegate = Function.createDelegate(this, this.chooseItems); 
}
ise.Products.KitProductItemOptionalGroup.registerClass('ise.Products.KitProductItemOptionalGroup', ise.Products.KitProductItemGroup);
ise.Products.KitProductItemOptionalGroup.prototype = {
    unSelectAll : function() {
        for(var ctr=0; ctr<this.items.length; ctr++) {
            var current = this.items[ctr];
            current.setIsSelected(false, this);
        }
        
        this.chooseItems(null);
        
        this.onSelectionChanged();
    },
    
    chooseItems : function(selectedItem) {
        if(arguments.length == 0) {
            var selectedItems = this.getSelectedItems();
            if(selectedItems.length > 0) {
                selectedItem = selectedItems[0];
            }
            else {
                selectedItem = null;
            }
        }
        
        for(var ctr=0; ctr<this.items.length; ctr++) {
            var current = this.items[ctr];
            if(selectedItem) {
                if(current != selectedItem) {
                    current.setIsSelected(false, this);
                }
                current.compareWith(selectedItem);
            }
            else {
                current.computeDelta();
            }
        }
    }
}

ise.Products.KitProduct = function(id, itemCode, itemType) {
    ise.Products.KitProduct.initializeBase(this, [id, itemCode, itemType]);
    
    this.items = new Array();
    this.compositionChangedEventHandlers = new Array();
    this.groups = new Array();
    
    var handler = Function.createDelegate(this, this.onCompositionChanged);
    this.addUnitMeasureChangedEventHandler(handler); 
}
ise.Products.KitProduct.registerClass('ise.Products.KitProduct', ise.Products.Product);
ise.Products.KitProduct.prototype = {
    getGroup : function(id) {
        for(var ctr=0; ctr<this.groups.length; ctr++) {
            var group = this.groups[ctr];
            if(group.getId() == id) {
                return group;
            }
        }
        return null;
    },
    
    getGroups : function() { return this.groups; },
    
    getKitPrice : function() {
        var kitPrice = 0;
        for(var ctr=0; ctr<this.groups.length; ctr++) {
            var group = this.groups[ctr];
            var items = group.getSelectedItems();
            for(var ictr=0; ictr<items.length; ictr++) {
                var item = items[ictr];
                if(item) {
                    kitPrice += item.getPrice();
                }
            }
        }
        kitPrice = kitPrice - (this.getKitDiscount() * kitPrice);
        return kitPrice * this.getUnitMeasureQuantity();
    },

    getCurrencySymbol: function () {
        var group = this.groups[0];
        return group.getCurrencySymbol();

    },
    
    getComposition: function () {
        var compositions = new Array();
        for(var gctr=0; gctr<this.groups.length; gctr++) {
            var group = this.groups[gctr];
            var items = group.getSelectedItems();
            for(var ictr=0; ictr<items.length; ictr++) {
                var item = items[ictr];
                var itemId = Math.abs((this.id - item.getId()));
                compositions.push(group.getId()+'+'+itemId);
            }
        }
        return compositions;
    },
    
    persistComposition : function() {
        var compositions = this.getComposition();        
        var items = getElementsByClassName('input', 'KitItems');
        for(var ctr=0; ctr<items.length; ctr++) {
            var elem = items[ctr];
            elem.value = compositions;
        }
    },
    
    registerGroup : function(group) {
        if(group) {
            this.groups.push(group);
            var handler = Function.createDelegate(this, this.groupSelectionChangedEventHandler);
            group.addSelectionChangedEventHandler(handler); 
        }
    },
    
    groupSelectionChangedEventHandler : function() { this.onCompositionChanged(); },
    
    addCompositionChangedEventHandler : function(handler) { this.compositionChangedEventHandlers.push(handler); },
    
    onCompositionChanged : function() {
        for(var ctr=0; ctr<this.compositionChangedEventHandlers.length; ctr++) {
            var handler = this.compositionChangedEventHandlers[ctr];
            handler(ctr);
        }
    }
}

ise.Products.PriceDeltaControl = function(id, clientId) {
    this.id = id;
    this.ctrl = $getElement(clientId);
},
ise.Products.PriceDeltaControl.registerClass('ise.Products.PriceDeltaControl');
ise.Products.PriceDeltaControl.prototype = {
    setProduct : function(product) {
        if(product) {
            this.product = product;
            var handler = Function.createDelegate(this, this.controlDeltaPriceChangedEventHandler);
            this.product.addDeltaPriceChangedEventHandler(handler);
            this.buildDisplay();
        }
    },
    
    buildDisplay: function () {
        if(this.product.getIsSelected()) {
            this.ctrl.innerHTML = ise.StringResource.getString('showproduct.aspx.100');
        }
        else {
            var display = '';
            if (this.product.getDeltaPrice) {
                var delta = this.product.getDeltaPrice();
                if (delta >= 0) {
                    display = ise.StringResource.getString('showproduct.aspx.10') + ' ' + delta.localeFormat('c');
                }
                else {
                    display = ise.StringResource.getString('showproduct.aspx.11') + ' ' + Math.abs(delta).localeFormat('c');
                }
            }
            this.ctrl.innerHTML = display;
        }
    },
    controlDeltaPriceChangedEventHandler : function(product) { this.buildDisplay(); }   
}

ise.Products.KitItemRadioControl = function(id, clientId) {
    this.id = id;
    
    this.ctrl = $getElement(clientId);
    this.ctrl.onclick = Function.createDelegate(this, this.onControlSelected); 
    
    this.product = null;
}
ise.Products.KitItemRadioControl.registerClass('ise.Products.KitItemRadioControl');
ise.Products.KitItemRadioControl.prototype = {
    getId : function() { return this.id; },
    
    setProduct: function (product) {
        if(product) {
            this.product = product;
            if(this.product.addSelectedChangedEventHandler) {
                var handler = Function.createDelegate(this, this.onProductSelectedChanged);
                this.product.addSelectedChangedEventHandler(handler); 
            }
        }
    },

    getProduct : function() { return this.product; },
    
    onProductSelectedChanged : function() { this.ctrl.checked = this.product.getIsSelected(); },
    
    onControlSelected : function() {
        if(this.product) { this.product.setIsSelected(this.ctrl.checked); }
    }
}

ise.Products.KitItemCheckBoxControl = function(id, clientId) {
    this.id = id;
    
    this.ctrl = $getElement(clientId);
    this.ctrl.onclick = Function.createDelegate(this, this.onControlSelected); 
    
    this.product = null;
}
ise.Products.KitItemCheckBoxControl.registerClass('ise.Products.KitItemCheckBoxControl');
ise.Products.KitItemCheckBoxControl.prototype = {
    getId : function() { return this.id; },
    
    setProduct : function(product) {
        if(product) {
            this.product = product;
            var handler = Function.createDelegate(this, this.onProductSelectedChanged);
            this.product.addSelectedChangedEventHandler(handler); 
        }
    },

    getProduct : function() { return this.product; },
    
    onProductSelectedChanged : function() { this.ctrl.checked = this.product.getIsSelected(); },
    
    onControlSelected : function() {
        if(this.product) { this.product.setIsSelected(this.ctrl.checked); }
    }
}

ise.Products.KitDropDownOptionControl = function(id) {
    this.id = id;
    this.product = null;
    this.shouldDisplayPriceDelta = true;
}
ise.Products.KitDropDownOptionControl.registerClass('ise.Products.KitDropDownOptionControl');
ise.Products.KitDropDownOptionControl.prototype = {
    getId : function() { return this.id; },
    
    setProduct : function(product) {
        if(product) { this.product = product; }
    },
    
    compareWith : function(other) { this.product.compareWith(other.product); },
    
    getIsSelected : function() { return this.product && this.product.getIsSelected(); },
    
    setIsSelected : function(included) { this.product.setIsSelected(included); },
    
    setShouldDisplayPriceDelta : function(shouldDisplay) { this.shouldDisplayPriceDelta = shouldDisplay; },
    
    getDisplay : function() {
        if(this.shouldDisplayPriceDelta && this.product) {
            if(this.product.getIsSelected()) {
                return this.product.getName();
            }
            else {
                var display = '';
;                if(this.product.getDeltaPrice) {
                    var delta = this.product.getDeltaPrice();
                    
                    if(delta>=0) {
                        display = this.product.getName() +  ', ' + ise.StringResource.getString('showproduct.aspx.10') + ' ' + delta.localeFormat('c');
                    }
                    else {
                        display = this.product.getName() +  ', ' + ise.StringResource.getString('showproduct.aspx.11') + ' ' + Math.abs(delta).localeFormat('c');
                    }
                    
                    if(this.product.getHasVat()) {
                        display += ' ' + ise.StringResource.getString('showproduct.aspx.37');
                    }
                }
                else {
                    display = this.product.getName();
                }
                return display;
            }
        }
        else {
            return this.product.getName();
        }
    }   
}

ise.Products.KitDropDownGroupControl = function(id, clientId) {
    this.id = id;
    this.ctrl = $getElement(clientId);
    this.ctrl.onchange = Function.createDelegate(this, this.onOptionChanged); 
    this.controls = new Array();
}
ise.Products.KitDropDownGroupControl.registerClass('ise.Products.KitDropDownGroupControl');
ise.Products.KitDropDownGroupControl.prototype = {
    getId : function() {
        return this.id;
    },
    
    registerControl : function(control) {
        if(control) {
            this.controls.push(control);
            if(control.getIsSelected()) {
                this.selectedControl = control;
            }
        }
    },
    
    onOptionChanged : function() {
        var index = this.ctrl.selectedIndex;
        if(index < this.controls.length) {
            this.selectedControl = this.controls[index];
            this.selectedControl.setIsSelected(true);
        }
        this.buildDisplay();
    },
    
    buildDisplay : function() {
        if(this.controls.length == 0) return;
        if(this.selectedControl) {
            this.ctrl.options.length = 0;
            var index = 0;
            for(var ctr=0; ctr<this.controls.length; ctr++) {
                var currentControl = this.controls[ctr];
                if(currentControl == this.selectedControl) {
                    index = ctr;
                }
                this.ctrl.options[ctr] = new Option(currentControl.getDisplay(), currentControl.getId());

                if (currentControl.product && currentControl.product.getIconImage) {
                    this.ctrl.options[ctr].setAttribute("data-imgsource", currentControl.product.getIconImage().src);
                }
            }
            
            this.ctrl.selectedIndex = index;
        }
        else {
            this.selectedControl = this.controls[0];
        }
    }
}

ise.Products.KitProductNoneItem = function(selected) {
    this.selected = selected;
    this.group = null;
}
ise.Products.KitProductNoneItem.registerClass('ise.Products.KitProductNoneItem');
ise.Products.KitProductNoneItem.prototype = {
    setGroup : function(group) { this.group = group; },
    
    getName : function() { return "None"; },
    
    setIsSelected : function(selected) {
        if(selected) { this.group.unSelectAll(); }
        this.selected = selected;
    },
    
    getIsSelected : function() { return this.selected; }
    
}

ise.Products.KitPriceControl = function(id, clientId) {
    this.id = id;
    this.ctrl = $getElement(clientId);
    this.kitProduct = null;
    this.lblPrice = $getElement(clientId + '_Price');
}
ise.Products.KitPriceControl.registerClass('ise.Products.KitPriceControl');
ise.Products.KitPriceControl.prototype = {
    setKitProduct: function (kitProduct) {
        if (kitProduct) {
            this.kitProduct = kitProduct;
            var handler = Function.createDelegate(this, this.kitCompositionChangedEventHandler);
            this.kitProduct.addCompositionChangedEventHandler(handler);
            this.buildDisplay();
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },

    notify: function (product) {
        if (product.getId() == this.id) { this.setKitProduct(product); }
    },

    kitCompositionChangedEventHandler: function () { this.buildDisplay(); },

    buildDisplay: function () {
        this.lblPrice.innerHTML = '';
        
        var composition = this.kitProduct.getComposition().toString();
        var numberDecimal = 'n' + this.kitProduct.getNumberOfDigitsAfterDecimal();
        var currencySymbol = this.kitProduct.getCurrencySymbol();
        
        if (this.kitProduct.getHasVat() &&
            this.kitProduct.getVatSetting() == ise.Constants.VAT_SETTING_INCLUSIVE) {

            var lblPriceLabel = document.createElement('SPAN');
            lblPriceLabel.innerHTML = ise.StringResource.getString('showproduct.aspx.28');
            this.lblPrice.appendChild(lblPriceLabel);

            var lblPriceValue = document.createElement('SPAN');
            lblPriceValue.innerHTML = '<i>' + ise.StringResource.getString('showproduct.aspx.45') + '</i>';
            this.lblPrice.appendChild(lblPriceValue);

            var delUpdatePrice = function (price) {
                lblPriceValue.innerHTML = ise.CurrencyFormatter.formatMoneyByCurrency(price, currencySymbol) + ' ' + ise.StringResource.getString('showproduct.aspx.38');
            };

            var service = new ActionService();
            service.GetItemPrice(this.kitProduct.getItemCode(),
                                this.kitProduct.getItemType(),
                                this.kitProduct.getUnitMeasure(),
                                this.kitProduct.getComposition().toString(),
                                delUpdatePrice);
        }
        else
        {
            var kitPrice = this.kitProduct.getKitPrice();
            var lblPriceValue = document.createElement('SPAN');
            lblPriceValue.innerHTML = ise.StringResource.getString('showproduct.aspx.28') + ' ' + ise.CurrencyFormatter.formatMoneyByCurrency(kitPrice, currencySymbol);
            this.lblPrice.appendChild(lblPriceValue);
            if (this.kitProduct.getHasVat())
            {
                var lblVat = document.createElement('SPAN');
                lblVat.innerHTML = '&nbsp;' + ise.StringResource.getString('showproduct.aspx.37');
                lblVat.className = 'VATLabel';
                this.lblPrice.appendChild(lblVat);
            }
        }
    }
}

ise.Products.KitDetailsControl = function(id) {
    this.id = id;
    
    this.lnkHeader = $getElement('lnkKitDetailHeader_' + id);
    this.lnkHeader.onclick = Function.createDelegate(this, this.onHeaderLinkClicked);
    
    this.pnlDetails = $getElement('pnlKitDetails_' + id);
    
    this.kitProduct = null;
}
ise.Products.KitDetailsControl.registerClass('ise.Products.KitDetailsControl');
ise.Products.KitDetailsControl.prototype = {
    setKitProduct : function(kitProduct) {
        this.kitProduct = kitProduct;
        var handler = Function.createDelegate(this, this.kitCompositionChangedEventHandler);
        this.kitProduct.addCompositionChangedEventHandler(handler);
        this.buildDisplay();
    },
    
    onHeaderLinkClicked : function() {
        if(this.pnlDetails.style.display == "") {
            this.lnkHeader.innerHTML = ise.StringResource.getString('showproduct.aspx.26');
            this.pnlDetails.style.display = "none";
        }
        else {
            this.lnkHeader.innerHTML = ise.StringResource.getString('showproduct.aspx.27');
            this.pnlDetails.style.display = "";
        }
    },
    
    kitCompositionChangedEventHandler : function() { this.buildDisplay(); },
    
    buildDisplay : function() {
        this.pnlDetails.innerHTML = '';
        
        var ul = document.createElement('ul');
        this.pnlDetails.appendChild(ul);
        
        var kitGroups = this.kitProduct.getGroups();
        for(var gctr=0; gctr<kitGroups.length; gctr++) {
            var currentGroup = kitGroups[gctr];                
            var items = currentGroup.getSelectedItems();
            for(var ictr=0; ictr<items.length; ictr++) {
                var item = items[ictr];
                var li = document.createElement('li');
                li.innerHTML = item.getName();
                
                ul.appendChild(li);
            }
        }
    }
}

ise.Products.KitLoyaltyPointsControl = function (id, clientId, purchaseMultiplier) {
    this.id = id;
    this.ctrl = $getElement(clientId);
    this.purchaseMultiplier = purchaseMultiplier;
},
ise.Products.KitLoyaltyPointsControl.registerClass('ise.Products.KitLoyaltyPointsControl');
ise.Products.KitLoyaltyPointsControl.prototype = {
    setProduct: function (product) {
        if (product) {
            this.product = product;
            var handler = Function.createDelegate(this, this.controlDeltaPriceChangedEventHandler);
            this.product.addCompositionChangedEventHandler(handler);
            this.buildDisplay();
        }
        else {
            ise.Products.ProductController.addObserver(this);
        }
    },
    notify: function (product) {
        if (product.getId() == this.id) { this.setProduct(product); }
    },
    buildDisplay: function () {
        if (this.product) {
            if (!this.product.isDontEarnPoints) {
                var price = parseInt(this.product.getKitPrice());
                var points = price * this.purchaseMultiplier;
                if (points > 0) {
                    var pnlLoyaltyPoints = this.ctrl;
                    $(pnlLoyaltyPoints).find(".points").text(points);
                    $(pnlLoyaltyPoints).show();
                }
            }
        }
    },

    controlDeltaPriceChangedEventHandler: function (product) { this.buildDisplay(); }
}

ise.Products.KitSideBarControl = function() {
    this.placeHolder = $getElement('KitPlaceHolder');
    this.sideBar = $getElement('KitSideBar');    
    
    this.vOffset = 10;
    this.hOffset = 10;
}

function floatKitSideBar() {
    var placeHolder = $getElement('KitPlaceHolder');
    var sideBar = $getElement('KitSideBar');
    
    var vOffset = 10;
    var hOffset = 10;
    var py = 0;
    var px = 0;
    var mv = 0;
    
    var pageY = 0;
    pageY = (document.body.scrollTop > 0) ? document.body.scrollTop : pageY;
    pageY = (document.documentElement.scrollTop > 0) ? document.documentElement.scrollTop : pageY;     

    var phY = GetElementPosition(placeHolder).y;
    if(pageY < phY) {
        py = phY;
    }
    else {
        py = pageY + vOffset;
        mv = ( py + sideBar.offsetTop) / 2;            
    }
    
    mv = Math.abs(py - sideBar.offsetTop) / 2;
    mv = mv > 1 ? mv : 0;
    sideBar.style.top = (py + mv) + px;
    
    /*********************************/
    var mm = $getElement('KitPlaceHolder');
    if($getElement('KitPlaceHolder') == null) {
        return;
    }
    
    var my = 0;
    my = (document.body.scrollTop > 0) ? document.body.scrollTop : my;
    my = (document.documentElement.scrollTop > 0) ? document.documentElement.scrollTop : my;
    var mmy = GetElementPosition(mm).y;

    var sideBar = $getElement("KitSideBar");
    if (my < mmy) {
        my = mmy;
    }      
    else {
        my = my + 10;
        mv = (my + sideBar.offsetTop) / 2;
    }
    
    var mv = Math.abs(my - sideBar.offsetTop) / 2;
    mv = mv > 1 ? mv : 0;
    sideBar.style.top = (my + mv) + "px";

    var dw = 0;
    dw = (document.body.clientWidth > 0) ? document.body.clientWidth : dw;
    dw = (document.documentElement.clientWidth > 0) ? document.documentElement.clientWidth : dw;

    var hx = GetElementPosition(mm).x;
    var sw = GetElementPosition(sideBar).width;
    var bx =  (dw - (sw + 10));
    
    if(bx > hx) {
        sideBar.style.left = hx + "px";
    }
    else {
        sideBar.style.left = bx + "px";
    }        

    setTimeout("floatKitSideBar()", 50);
}

function GetElementPosition(element)
{
       var result = new Object();
       result.x = 0;
       result.y = 0;
       result.width = 0;
       result.height = 0;
       result.x = element.offsetLeft;
       result.y = element.offsetTop;
       var parent = element.offsetParent;
       while (parent) {
               result.x += parent.offsetLeft;
               result.y += parent.offsetTop;
               parent = parent.offsetParent;
       }
       result.width = element.offsetWidth;
       result.height = element.offsetHeight;
       return result;
}


var maxitemtocompare = 5;
var comparepanelname = '#minicompare_panel';
var CompareNowButtonid = '#CompareNowButton';
var ImgLinkid = '#ImgLink_';
var Imgid = '#Imgid_';
var removelinkid = '#removelinkid_';
var xmlpackage ='productcompare.xml.config'
// reload minicompare upon load.
$(document).ready(function () {
    rebuildProductCompareContainer();
    setItemTabPageDetails();
});

function setCompareDefaults(max, pCompareNowButtonid, pImgLinkid, pImgid, premovelinkid, pxmlpackage) {
    if (max < 2) { max = 2; }
    if (max > 5) { max = 5; }
    
    xmlpackage = pxmlpackage;

    maxitemtocompare = max;
    CompareNowButtonid = '#'+pCompareNowButtonid;
    ImgLinkid = '#' + pImgLinkid;
    Imgid = '#' + pImgid;
    removelinkid = '#' + premovelinkid;
}

function findIndexOfElementInArray(elem, arraylist) {
    var elemindex = -1;
    for (var i = 0; i < arraylist.length; i++) {
        if (arraylist[i] == elem) {elemindex = i;}
    }
    return elemindex;
}

// method for add to compare checkbox
function showDifference(elem) {
    if (!elem.value) { return; }
    var iSChecked = elem;
    $('.CompareAttributeRow').children().each(
       function () {
           var s = $(this).html().toLowerCase();
           if (iSChecked.checked) {
               if (s.indexOf('equalattributevalue') != -1) {
                   $(this).parent().attr('bgcolor', '#F9F69D');
               }
               else {
                   $(this).parent().attr('bgcolor', 'White');
               }
           }
           else {
               $(this).parent().attr('bgcolor', 'White');
           }
       });
 }

function addRemoveCompare(elem) {
    var selectedItemStr = "";
    var arrSelected = new Array();
    selectedItemStr = readCookie("cia");

    if (selectedItemStr.length > 0) {arrSelected = selectedItemStr.split('%');}
    if (!elem.value) { return; }

    var iSChecked = elem;
    var found = findIndexOfElementInArray(elem.value, arrSelected);
    if (iSChecked.checked && found == -1) {
        if (maxitemtocompare > arrSelected.length) {
            selectedItemStr = addToCompare(elem.value);
        }
        else { updateCompareCheckedValue(false, elem.value); }
    }
    if (!iSChecked.checked && found >= 0) {selectedItemStr = removeToCompare(elem.value);}
    return selectedItemStr;
}

// method for add to compare button
function addToCompare(itemID) {
    var selectedItemStr = "";
    var arrSelected = new Array();

    selectedItemStr = readCookie("cia");
    if (selectedItemStr.length > 0) {arrSelected = selectedItemStr.split('%');}

    var itemIDToAdd = itemID;
    if (!itemIDToAdd) { return; }

    var found = findIndexOfElementInArray(itemIDToAdd.toString(), arrSelected);
    if (found == -1) { arrSelected.push(itemIDToAdd.toString()); }

    selectedItemStr = "";
    for (var i = 0; i < arrSelected.length; i++) {
        selectedItemStr = selectedItemStr + "%" + arrSelected[i];
    }
    selectedItemStr = selectedItemStr.slice(1, selectedItemStr.length);
    upadateCookie("cia", selectedItemStr);
    rebuildProductCompareContainer();
    return selectedItemStr;
}

// method for remove to compare button
function removeToCompare(itemID) {
    var selectedItemStr = "";
    var arrSelected = new Array();

    selectedItemStr = readCookie("cia");
    if (selectedItemStr.length > 0) {arrSelected = selectedItemStr.split('%');}

    var itemIDToAdd = itemID;
    if (!itemIDToAdd) { return; }

    var found = findIndexOfElementInArray(itemIDToAdd.toString(), arrSelected);
    if (found >= 0) {
        arrSelected.splice(found, 1);
        updateCompareCheckedValue(false, itemID);
    }

    selectedItemStr = "";
    for (var i = 0; i < arrSelected.length; i++) {
        selectedItemStr = selectedItemStr + "%" + arrSelected[i];
    }
    selectedItemStr = selectedItemStr.slice(1, selectedItemStr.length);
    upadateCookie("cia", selectedItemStr);
    rebuildProductCompareContainer();
    return selectedItemStr;
}


// methof for Cookie update
function upadateCookie(name, value) { eraseCookie(name); createCookie(name, value); return readCookie(name) }
function createCookie(name, value) { document.cookie = name + "=" + value + "; path=/" }

function readCookie(name) {
    var nameEQ = name + "=";
    var ca = document.cookie.split(';');
    for (var i = 0; i < ca.length; i++) {
        var c = ca[i];
        while (c.charAt(0) == ' ') c = c.substring(1, c.length);
        if (c.indexOf(nameEQ) == 0) return c.substring(nameEQ.length, c.length);
    }
    return "";
}

function eraseCookie(name) { createCookie(name, ""); }

// this will rebuild the compare container
//var arrCompareImageUrl = new Array();

function rebuildProductCompareContainer() {
    var selectedItemStr = "";
    var arrSelected = new Array();
    var arrSelectedInt = new Array();

    selectedItemStr = readCookie("cia");
    if (selectedItemStr.length > -1) {
        arrSelected = selectedItemStr.split('%');

        var itemIDToAdd = "";
        arrCompareImageUrl = new Array();

        for (var i = 0; i < arrSelected.length; i++) {
            itemIDToAdd = arrSelected[i];
            if (!itemIDToAdd) { continue; }
            arrSelectedInt.push(parseInt(itemIDToAdd));
        }

        var jsonText = JSON.stringify({ productIDs: arrSelectedInt, includejavascript: false, xmlpackagename: xmlpackage});
        $.ajax({
            type: "POST",
            url: "ActionService.asmx/GetProductCompareImageLinks",
            contentType: "application/json; charset=utf-8",
            data: jsonText,
            dataType: "json",
            success: GetProductCompareImageLinksSucceeded
        });
    }
    else { $(comparepanelname).children().remove(); }
}

function GetProductCompareImageLinksSucceeded(result) {
    var returnlist = result.d;
    createMiniCompareTable(returnlist);
}

function createMiniCompareTable(linksAndPackage) {
    var selectedItemStr = "";
    var arrSelected = new Array();

    selectedItemStr = readCookie("cia");
    if (selectedItemStr.length > 0) {
        arrSelected = selectedItemStr.split('%');
    }

    var arrCompareImageUrl = new Array();
    var packagearray = new Array();
    var splitimageUrls = new Array();
    var package;

    if (linksAndPackage.length > 0)
    {arrCompareImageUrl = linksAndPackage[0]; }

    if (linksAndPackage.length > 1) {
        packagearray = linksAndPackage[1];
        package = packagearray[0];
    }

    $(comparepanelname).children().remove();
    if (package.length > 0) {
        
        $(comparepanelname).html(package);

        //get image links
        for (var i = 0; i < arrCompareImageUrl.length; i++) {

            var imageUrl = arrCompareImageUrl[i];
            if (!imageUrl) { continue; }

            splitimageUrls = imageUrl.split("\n");
            if (splitimageUrls.length == 0) { continue; }

            //get imageids
            var id = arrSelected[i];
            var imghreflinkid = ImgLinkid + id.toString();
            var imgboxid = Imgid + id.toString();
           
            //get image details
            var imghref = '""';
            var imgsrc = '""';
            var imgalt = '""';
            var imgtitle = '""';
            var j = 0;
            for (j = 0; j < splitimageUrls.length; j++) {
                if (j == 0) { imghref = splitimageUrls[j].split("=")[1]; }
                if (j == 1) { imgsrc = splitimageUrls[j].split("=")[1]; }
                if (j == 2) { imgalt = splitimageUrls[j].split("=")[1]; }
                if (j == 3) { imgtitle = splitimageUrls[j].split("=")[1]; }   
            }

            //assign details
            if (imghref) { $(imghreflinkid).attr('href', imghref.replace("\r", "")); }
            if (imgsrc) { $(imgboxid).attr('src', imgsrc.replace("\r", "")); }
            if (imgalt) { $(imgboxid).attr('alt', imgalt.replace("\r", "")); }
            if (imgtitle) { $(imgboxid).attr('title', imgtitle.replace("\r", "")); }
        }

        //update checkbox
        if (arrSelected.length == 0) { return}
        for (var x = 0; x < arrSelected.length; x++) {
            updateCompareCheckedValue(true,arrSelected[x])
        }
    }

    if (arrSelected.length > 1) { $(CompareNowButtonid).removeAttr('disabled'); }
    else { $(CompareNowButtonid).attr('disabled', 'disabled'); }
}

function updateCompareCheckedValue(checked, id) {
    var elemName = '#chkcom_' + id.toString();

    var elem = $(elemName);
    if (!elem) { return; }

    if (checked) {
        elem.attr('checked', 'checked');
    }
    else {
        elem.removeAttr('checked');
    }
}
// for tab page events
var itemTabDetails = new Array(6);
function setItemTabPageDetails() {
    var panelctr;
    for (var i = 0; i < itemTabDetails.length; i++) {
        panelctr = i + 1;
        itemTabDetails[i] = $("#pagetabcontent_panel_" + panelctr.toString()).html();
        if (!$("#pagetabcontent_panel_" + panelctr.toString()).text()) { itemTabDetails[i] = ""; }
    }

    $("#pagetabcontent_panel").children().remove();
    hideTabPageHeaders();
}

function hideTabPageHeaders() {
    var hastabheader = false;
    var hasselected = false;
    var selectedtabpageindex = -1;
    for (var k = 0; k < itemTabDetails.length; k++) {
        if (!itemTabDetails[k]) { $("#tabpageheader_" + (k+1).toString()).remove(); continue; }
        else {
            if (!hasselected) { hasselected = true;selectedtabpageindex = k; }
         }
        hastabheader = true;

    }
    if (!hastabheader) { $("itemdetailtabcontorl").hide(); }
    if (selectedtabpageindex > -1) {SelectTabPageHeader(selectedtabpageindex+1); }
}

function SelectTabPageHeader(tabindex) {
    if ($("#pagetabcontent_panel").html()==null) { return; }
    $("#pagetabcontent_panel").children().remove();
    
    var j = 1;
    for (j = 1; j < itemTabDetails.length + 1; j++) {
        SetTabPageHeaderStyle(j, (j == tabindex));
        if (j == tabindex) {
            $("#pagetabcontent_panel").html(itemTabDetails[j - 1]) 
            
            if(tabindex == 6 && $("#tabpageheader_" + tabindex.toString()).html().toLowerCase() == "comments") {
                ShowSocialMediaComments();
            }
        }
    }
}

function SetTabPageHeaderStyle(tabindex, isselected) {
    var selectedStyle = 'border-color: #000000; border-width: 1px; border-style: solid solid none solid; width:160px'
    var unselectedStyle = 'border-color: #000000; border-width: 1px; border-style: solid; width:160px; background-color: Silver;'
    var endlineStyle = 'border-color: #000000; border-width: 1px; border-style: none none solid none; width:'

    if (!$("#tabpageheader_" + tabindex.toString()).html()) { return; }

    if (isselected) {
        $("#tabpageheader_" + tabindex.toString()).attr('style', selectedStyle);
       
    }
    else {
        $("#tabpageheader_" + tabindex.toString()).attr('style', unselectedStyle);

    }

    if (!$("#tabpageheader_endline").html()) { return; }

    var tabpagecount = 0;
    for (var k = 0; k < itemTabDetails.length; k++) {
        if (!itemTabDetails[k]) { tabpagecount = tabpagecount + 1; }
    }
    endlineStyle = endlineStyle + (60 + (60 * tabpagecount)).toString() + 'px';

    $("#tabpageheader_endline").attr('style', endlineStyle);
}

function ShowSocialMediaComments() {
    var d = document;
    var s = "script";
    var id = "facebook-jssdk";

    $("#" + id).remove();
    var js, fjs = d.getElementsByTagName(s)[0];

    if (d.getElementById(id)) return;

    js = d.createElement(s); js.id = id;

    js.src = "//connect.facebook.net/en_US/all.js#xfbml=1";

    fjs.parentNode.insertBefore(js, fjs);
}
/*!
 * accounting.js v0.3.2, copyright 2011 Joss Crowcroft, MIT license, http://josscrowcroft.github.com/accounting.js
 */
(function(p,z){function q(a){return!!(""===a||a&&a.charCodeAt&&a.substr)}function m(a){return u?u(a):"[object Array]"===v.call(a)}function r(a){return"[object Object]"===v.call(a)}function s(a,b){var d,a=a||{},b=b||{};for(d in b)b.hasOwnProperty(d)&&null==a[d]&&(a[d]=b[d]);return a}function j(a,b,d){var c=[],e,h;if(!a)return c;if(w&&a.map===w)return a.map(b,d);for(e=0,h=a.length;e<h;e++)c[e]=b.call(d,a[e],e,a);return c}function n(a,b){a=Math.round(Math.abs(a));return isNaN(a)?b:a}function x(a){var b=c.settings.currency.format;"function"===typeof a&&(a=a());return q(a)&&a.match("%v")?{pos:a,neg:a.replace("-","").replace("%v","-%v"),zero:a}:!a||!a.pos||!a.pos.match("%v")?!q(b)?b:c.settings.currency.format={pos:b,neg:b.replace("%v","-%v"),zero:b}:a}var c={version:"0.3.2",settings:{currency:{symbol:"$",format:"%s%v",decimal:".",thousand:",",precision:2,grouping:3},number:{precision:0,grouping:3,thousand:",",decimal:"."}}},w=Array.prototype.map,u=Array.isArray,v=Object.prototype.toString,o=c.unformat=c.parse=function(a,b){if(m(a))return j(a,function(a){return o(a,b)});a=a||0;if("number"===typeof a)return a;var b=b||".",c=RegExp("[^0-9-"+b+"]",["g"]),c=parseFloat((""+a).replace(/\((.*)\)/,"-$1").replace(c,"").replace(b,"."));return!isNaN(c)?c:0},y=c.toFixed=function(a,b){var b=n(b,c.settings.number.precision),d=Math.pow(10,b);return(Math.round(c.unformat(a)*d)/d).toFixed(b)},t=c.formatNumber=function(a,b,d,i){if(m(a))return j(a,function(a){return t(a,b,d,i)});var a=o(a),e=s(r(b)?b:{precision:b,thousand:d,decimal:i},c.settings.number),h=n(e.precision),f=0>a?"-":"",g=parseInt(y(Math.abs(a||0),h),10)+"",l=3<g.length?g.length%3:0;return f+(l?g.substr(0,l)+e.thousand:"")+g.substr(l).replace(/(\d{3})(?=\d)/g,"$1"+e.thousand)+(h?e.decimal+y(Math.abs(a),h).split(".")[1]:"")},A=c.formatMoney=function(a,b,d,i,e,h){if(m(a))return j(a,function(a){return A(a,b,d,i,e,h)});var a=o(a),f=s(r(b)?b:{symbol:b,precision:d,thousand:i,decimal:e,format:h},c.settings.currency),g=x(f.format);return(0<a?g.pos:0>a?g.neg:g.zero).replace("%s",f.symbol).replace("%v",t(Math.abs(a),n(f.precision),f.thousand,f.decimal))};c.formatColumn=function(a,b,d,i,e,h){if(!a)return[];var f=s(r(b)?b:{symbol:b,precision:d,thousand:i,decimal:e,format:h},c.settings.currency),g=x(f.format),l=g.pos.indexOf("%s")<g.pos.indexOf("%v")?!0:!1,k=0,a=j(a,function(a){if(m(a))return c.formatColumn(a,f);a=o(a);a=(0<a?g.pos:0>a?g.neg:g.zero).replace("%s",f.symbol).replace("%v",t(Math.abs(a),n(f.precision),f.thousand,f.decimal));if(a.length>k)k=a.length;return a});return j(a,function(a){return q(a)&&a.length<k?l?a.replace(f.symbol,f.symbol+Array(k-a.length+1).join(" ")):Array(k-a.length+1).join(" ")+a:a})};if("undefined"!==typeof exports){if("undefined"!==typeof module&&module.exports)exports=module.exports=c;exports.accounting=c}else"function"===typeof define&&define.amd?define([],function(){return c}):(c.noConflict=function(a){return function(){p.accounting=a;c.noConflict=z;return c}}(p.accounting),p.accounting=c)})(this);
/*! nouislider - 10.1.0 - 2017-07-28 13:09:54 */

!function(a){"function"==typeof define&&define.amd?define([],a):"object"==typeof exports?module.exports=a():window.noUiSlider=a()}(function(){"use strict";function a(a){return"object"==typeof a&&"function"==typeof a.to&&"function"==typeof a.from}function b(a){a.parentElement.removeChild(a)}function c(a){a.preventDefault()}function d(a){return a.filter(function(a){return!this[a]&&(this[a]=!0)},{})}function e(a,b){return Math.round(a/b)*b}function f(a,b){var c=a.getBoundingClientRect(),d=a.ownerDocument,e=d.documentElement,f=o(d);return/webkit.*Chrome.*Mobile/i.test(navigator.userAgent)&&(f.x=0),b?c.top+f.y-e.clientTop:c.left+f.x-e.clientLeft}function g(a){return"number"==typeof a&&!isNaN(a)&&isFinite(a)}function h(a,b,c){c>0&&(l(a,b),setTimeout(function(){m(a,b)},c))}function i(a){return Math.max(Math.min(a,100),0)}function j(a){return Array.isArray(a)?a:[a]}function k(a){a=String(a);var b=a.split(".");return b.length>1?b[1].length:0}function l(a,b){a.classList?a.classList.add(b):a.className+=" "+b}function m(a,b){a.classList?a.classList.remove(b):a.className=a.className.replace(new RegExp("(^|\\b)"+b.split(" ").join("|")+"(\\b|$)","gi")," ")}function n(a,b){return a.classList?a.classList.contains(b):new RegExp("\\b"+b+"\\b").test(a.className)}function o(a){var b=void 0!==window.pageXOffset,c="CSS1Compat"===(a.compatMode||"");return{x:b?window.pageXOffset:c?a.documentElement.scrollLeft:a.body.scrollLeft,y:b?window.pageYOffset:c?a.documentElement.scrollTop:a.body.scrollTop}}function p(){return window.navigator.pointerEnabled?{start:"pointerdown",move:"pointermove",end:"pointerup"}:window.navigator.msPointerEnabled?{start:"MSPointerDown",move:"MSPointerMove",end:"MSPointerUp"}:{start:"mousedown touchstart",move:"mousemove touchmove",end:"mouseup touchend"}}function q(){var a=!1;try{var b=Object.defineProperty({},"passive",{get:function(){a=!0}});window.addEventListener("test",null,b)}catch(a){}return a}function r(){return window.CSS&&CSS.supports&&CSS.supports("touch-action","none")}function s(a,b){return 100/(b-a)}function t(a,b){return 100*b/(a[1]-a[0])}function u(a,b){return t(a,a[0]<0?b+Math.abs(a[0]):b-a[0])}function v(a,b){return b*(a[1]-a[0])/100+a[0]}function w(a,b){for(var c=1;a>=b[c];)c+=1;return c}function x(a,b,c){if(c>=a.slice(-1)[0])return 100;var d,e,f,g,h=w(c,a);return d=a[h-1],e=a[h],f=b[h-1],g=b[h],f+u([d,e],c)/s(f,g)}function y(a,b,c){if(c>=100)return a.slice(-1)[0];var d,e,f,g,h=w(c,b);return d=a[h-1],e=a[h],f=b[h-1],g=b[h],v([d,e],(c-f)*s(f,g))}function z(a,b,c,d){if(100===d)return d;var f,g,h=w(d,a);return c?(f=a[h-1],g=a[h],d-f>(g-f)/2?g:f):b[h-1]?a[h-1]+e(d-a[h-1],b[h-1]):d}function A(a,b,c){var d;if("number"==typeof b&&(b=[b]),"[object Array]"!==Object.prototype.toString.call(b))throw new Error("noUiSlider ("+_+"): 'range' contains invalid value.");if(d="min"===a?0:"max"===a?100:parseFloat(a),!g(d)||!g(b[0]))throw new Error("noUiSlider ("+_+"): 'range' value isn't numeric.");c.xPct.push(d),c.xVal.push(b[0]),d?c.xSteps.push(!isNaN(b[1])&&b[1]):isNaN(b[1])||(c.xSteps[0]=b[1]),c.xHighestCompleteStep.push(0)}function B(a,b,c){if(!b)return!0;c.xSteps[a]=t([c.xVal[a],c.xVal[a+1]],b)/s(c.xPct[a],c.xPct[a+1]);var d=(c.xVal[a+1]-c.xVal[a])/c.xNumSteps[a],e=Math.ceil(Number(d.toFixed(3))-1),f=c.xVal[a]+c.xNumSteps[a]*e;c.xHighestCompleteStep[a]=f}function C(a,b,c){this.xPct=[],this.xVal=[],this.xSteps=[c||!1],this.xNumSteps=[!1],this.xHighestCompleteStep=[],this.snap=b;var d,e=[];for(d in a)a.hasOwnProperty(d)&&e.push([a[d],d]);for(e.length&&"object"==typeof e[0][0]?e.sort(function(a,b){return a[0][0]-b[0][0]}):e.sort(function(a,b){return a[0]-b[0]}),d=0;d<e.length;d++)A(e[d][1],e[d][0],this);for(this.xNumSteps=this.xSteps.slice(0),d=0;d<this.xNumSteps.length;d++)B(d,this.xNumSteps[d],this)}function D(b){if(a(b))return!0;throw new Error("noUiSlider ("+_+"): 'format' requires 'to' and 'from' methods.")}function E(a,b){if(!g(b))throw new Error("noUiSlider ("+_+"): 'step' is not numeric.");a.singleStep=b}function F(a,b){if("object"!=typeof b||Array.isArray(b))throw new Error("noUiSlider ("+_+"): 'range' is not an object.");if(void 0===b.min||void 0===b.max)throw new Error("noUiSlider ("+_+"): Missing 'min' or 'max' in 'range'.");if(b.min===b.max)throw new Error("noUiSlider ("+_+"): 'range' 'min' and 'max' cannot be equal.");a.spectrum=new C(b,a.snap,a.singleStep)}function G(a,b){if(b=j(b),!Array.isArray(b)||!b.length)throw new Error("noUiSlider ("+_+"): 'start' option is incorrect.");a.handles=b.length,a.start=b}function H(a,b){if(a.snap=b,"boolean"!=typeof b)throw new Error("noUiSlider ("+_+"): 'snap' option must be a boolean.")}function I(a,b){if(a.animate=b,"boolean"!=typeof b)throw new Error("noUiSlider ("+_+"): 'animate' option must be a boolean.")}function J(a,b){if(a.animationDuration=b,"number"!=typeof b)throw new Error("noUiSlider ("+_+"): 'animationDuration' option must be a number.")}function K(a,b){var c,d=[!1];if("lower"===b?b=[!0,!1]:"upper"===b&&(b=[!1,!0]),!0===b||!1===b){for(c=1;c<a.handles;c++)d.push(b);d.push(!1)}else{if(!Array.isArray(b)||!b.length||b.length!==a.handles+1)throw new Error("noUiSlider ("+_+"): 'connect' option doesn't match handle count.");d=b}a.connect=d}function L(a,b){switch(b){case"horizontal":a.ort=0;break;case"vertical":a.ort=1;break;default:throw new Error("noUiSlider ("+_+"): 'orientation' option is invalid.")}}function M(a,b){if(!g(b))throw new Error("noUiSlider ("+_+"): 'margin' option must be numeric.");if(0!==b&&(a.margin=a.spectrum.getMargin(b),!a.margin))throw new Error("noUiSlider ("+_+"): 'margin' option is only supported on linear sliders.")}function N(a,b){if(!g(b))throw new Error("noUiSlider ("+_+"): 'limit' option must be numeric.");if(a.limit=a.spectrum.getMargin(b),!a.limit||a.handles<2)throw new Error("noUiSlider ("+_+"): 'limit' option is only supported on linear sliders with 2 or more handles.")}function O(a,b){if(!g(b))throw new Error("noUiSlider ("+_+"): 'padding' option must be numeric.");if(0!==b){if(a.padding=a.spectrum.getMargin(b),!a.padding)throw new Error("noUiSlider ("+_+"): 'padding' option is only supported on linear sliders.");if(a.padding<0)throw new Error("noUiSlider ("+_+"): 'padding' option must be a positive number.");if(a.padding>=50)throw new Error("noUiSlider ("+_+"): 'padding' option must be less than half the range.")}}function P(a,b){switch(b){case"ltr":a.dir=0;break;case"rtl":a.dir=1;break;default:throw new Error("noUiSlider ("+_+"): 'direction' option was not recognized.")}}function Q(a,b){if("string"!=typeof b)throw new Error("noUiSlider ("+_+"): 'behaviour' must be a string containing options.");var c=b.indexOf("tap")>=0,d=b.indexOf("drag")>=0,e=b.indexOf("fixed")>=0,f=b.indexOf("snap")>=0,g=b.indexOf("hover")>=0;if(e){if(2!==a.handles)throw new Error("noUiSlider ("+_+"): 'fixed' behaviour must be used with 2 handles");M(a,a.start[1]-a.start[0])}a.events={tap:c||f,drag:d,fixed:e,snap:f,hover:g}}function R(a,b){if(a.multitouch=b,"boolean"!=typeof b)throw new Error("noUiSlider ("+_+"): 'multitouch' option must be a boolean.")}function S(a,b){if(!1!==b)if(!0===b){a.tooltips=[];for(var c=0;c<a.handles;c++)a.tooltips.push(!0)}else{if(a.tooltips=j(b),a.tooltips.length!==a.handles)throw new Error("noUiSlider ("+_+"): must pass a formatter for all handles.");a.tooltips.forEach(function(a){if("boolean"!=typeof a&&("object"!=typeof a||"function"!=typeof a.to))throw new Error("noUiSlider ("+_+"): 'tooltips' must be passed a formatter or 'false'.")})}}function T(a,b){a.ariaFormat=b,D(b)}function U(a,b){a.format=b,D(b)}function V(a,b){if(void 0!==b&&"string"!=typeof b&&!1!==b)throw new Error("noUiSlider ("+_+"): 'cssPrefix' must be a string or `false`.");a.cssPrefix=b}function W(a,b){if(void 0!==b&&"object"!=typeof b)throw new Error("noUiSlider ("+_+"): 'cssClasses' must be an object.");if("string"==typeof a.cssPrefix){a.cssClasses={};for(var c in b)b.hasOwnProperty(c)&&(a.cssClasses[c]=a.cssPrefix+b[c])}else a.cssClasses=b}function X(a,b){if(!0!==b&&!1!==b)throw new Error("noUiSlider ("+_+"): 'useRequestAnimationFrame' option should be true (default) or false.");a.useRequestAnimationFrame=b}function Y(a){var b={margin:0,limit:0,padding:0,animate:!0,animationDuration:300,ariaFormat:aa,format:aa},c={step:{r:!1,t:E},start:{r:!0,t:G},connect:{r:!0,t:K},direction:{r:!0,t:P},snap:{r:!1,t:H},animate:{r:!1,t:I},animationDuration:{r:!1,t:J},range:{r:!0,t:F},orientation:{r:!1,t:L},margin:{r:!1,t:M},limit:{r:!1,t:N},padding:{r:!1,t:O},behaviour:{r:!0,t:Q},multitouch:{r:!0,t:R},ariaFormat:{r:!1,t:T},format:{r:!1,t:U},tooltips:{r:!1,t:S},cssPrefix:{r:!1,t:V},cssClasses:{r:!1,t:W},useRequestAnimationFrame:{r:!1,t:X}},d={connect:!1,direction:"ltr",behaviour:"tap",multitouch:!1,orientation:"horizontal",cssPrefix:"noUi-",cssClasses:{target:"target",base:"base",origin:"origin",handle:"handle",handleLower:"handle-lower",handleUpper:"handle-upper",horizontal:"horizontal",vertical:"vertical",background:"background",connect:"connect",ltr:"ltr",rtl:"rtl",draggable:"draggable",drag:"state-drag",tap:"state-tap",active:"active",tooltip:"tooltip",pips:"pips",pipsHorizontal:"pips-horizontal",pipsVertical:"pips-vertical",marker:"marker",markerHorizontal:"marker-horizontal",markerVertical:"marker-vertical",markerNormal:"marker-normal",markerLarge:"marker-large",markerSub:"marker-sub",value:"value",valueHorizontal:"value-horizontal",valueVertical:"value-vertical",valueNormal:"value-normal",valueLarge:"value-large",valueSub:"value-sub"},useRequestAnimationFrame:!0};a.format&&!a.ariaFormat&&(a.ariaFormat=a.format),Object.keys(c).forEach(function(e){if(void 0===a[e]&&void 0===d[e]){if(c[e].r)throw new Error("noUiSlider ("+_+"): '"+e+"' is required.");return!0}c[e].t(b,void 0===a[e]?d[e]:a[e])}),b.pips=a.pips;var e=[["left","top"],["right","bottom"]];return b.style=e[b.dir][b.ort],b.styleOposite=e[b.dir?0:1][b.ort],b}function Z(a,e,g){function k(a,b){var c=wa.createElement("div");return b&&l(c,b),a.appendChild(c),c}function s(a,b){var c=k(a,e.cssClasses.origin),d=k(c,e.cssClasses.handle);return d.setAttribute("data-handle",b),d.setAttribute("tabindex","0"),d.setAttribute("role","slider"),d.setAttribute("aria-orientation",e.ort?"vertical":"horizontal"),0===b?l(d,e.cssClasses.handleLower):b===e.handles-1&&l(d,e.cssClasses.handleUpper),c}function t(a,b){return!!b&&k(a,e.cssClasses.connect)}function u(a,b){ia=[],ja=[],ja.push(t(b,a[0]));for(var c=0;c<e.handles;c++)ia.push(s(b,c)),ra[c]=c,ja.push(t(b,a[c+1]))}function v(a){l(a,e.cssClasses.target),0===e.dir?l(a,e.cssClasses.ltr):l(a,e.cssClasses.rtl),0===e.ort?l(a,e.cssClasses.horizontal):l(a,e.cssClasses.vertical),ha=k(a,e.cssClasses.base)}function w(a,b){return!!e.tooltips[b]&&k(a.firstChild,e.cssClasses.tooltip)}function x(){var a=ia.map(w);ea("update",function(b,c,d){if(a[c]){var f=b[c];!0!==e.tooltips[c]&&(f=e.tooltips[c].to(d[c])),a[c].innerHTML=f}})}function y(){ea("update",function(a,b,c,d,f){ra.forEach(function(a){var b=ia[a],d=S(qa,a,0,!0,!0,!0),g=S(qa,a,100,!0,!0,!0),h=f[a],i=e.ariaFormat.to(c[a]);b.children[0].setAttribute("aria-valuemin",d.toFixed(1)),b.children[0].setAttribute("aria-valuemax",g.toFixed(1)),b.children[0].setAttribute("aria-valuenow",h.toFixed(1)),b.children[0].setAttribute("aria-valuetext",i)})})}function z(a,b,c){if("range"===a||"steps"===a)return ta.xVal;if("count"===a){if(!b)throw new Error("noUiSlider ("+_+"): 'values' required for mode 'count'.");var d,e=100/(b-1),f=0;for(b=[];(d=f++*e)<=100;)b.push(d);a="positions"}return"positions"===a?b.map(function(a){return ta.fromStepping(c?ta.getStep(a):a)}):"values"===a?c?b.map(function(a){return ta.fromStepping(ta.getStep(ta.toStepping(a)))}):b:void 0}function A(a,b,c){function e(a,b){return(a+b).toFixed(7)/1}var f={},g=ta.xVal[0],h=ta.xVal[ta.xVal.length-1],i=!1,j=!1,k=0;return c=d(c.slice().sort(function(a,b){return a-b})),c[0]!==g&&(c.unshift(g),i=!0),c[c.length-1]!==h&&(c.push(h),j=!0),c.forEach(function(d,g){var h,l,m,n,o,p,q,r,s,t,u=d,v=c[g+1];if("steps"===b&&(h=ta.xNumSteps[g]),h||(h=v-u),!1!==u&&void 0!==v)for(h=Math.max(h,1e-7),l=u;l<=v;l=e(l,h)){for(n=ta.toStepping(l),o=n-k,r=o/a,s=Math.round(r),t=o/s,m=1;m<=s;m+=1)p=k+m*t,f[p.toFixed(5)]=["x",0];q=c.indexOf(l)>-1?1:"steps"===b?2:0,!g&&i&&(q=0),l===v&&j||(f[n.toFixed(5)]=[l,q]),k=n}}),f}function B(a,b,c){function d(a,b){var c=b===e.cssClasses.value,d=c?j:m,f=c?h:i;return b+" "+d[e.ort]+" "+f[a]}function f(a,f){f[1]=f[1]&&b?b(f[0],f[1]):f[1];var h=k(g,!1);h.className=d(f[1],e.cssClasses.marker),h.style[e.style]=a+"%",f[1]&&(h=k(g,!1),h.className=d(f[1],e.cssClasses.value),h.style[e.style]=a+"%",h.innerText=c.to(f[0]))}var g=wa.createElement("div"),h=[e.cssClasses.valueNormal,e.cssClasses.valueLarge,e.cssClasses.valueSub],i=[e.cssClasses.markerNormal,e.cssClasses.markerLarge,e.cssClasses.markerSub],j=[e.cssClasses.valueHorizontal,e.cssClasses.valueVertical],m=[e.cssClasses.markerHorizontal,e.cssClasses.markerVertical];return l(g,e.cssClasses.pips),l(g,0===e.ort?e.cssClasses.pipsHorizontal:e.cssClasses.pipsVertical),Object.keys(a).forEach(function(b){f(b,a[b])}),g}function C(){la&&(b(la),la=null)}function D(a){C();var b=a.mode,c=a.density||1,d=a.filter||!1,e=a.values||!1,f=a.stepped||!1,g=z(b,e,f),h=A(c,b,g),i=a.format||{to:Math.round};return la=pa.appendChild(B(h,d,i))}function E(){var a=ha.getBoundingClientRect(),b="offset"+["Width","Height"][e.ort];return 0===e.ort?a.width||ha[b]:a.height||ha[b]}function F(a,b,c,d){var f=function(f){return!pa.hasAttribute("disabled")&&(!n(pa,e.cssClasses.tap)&&(!!(f=G(f,d.pageOffset,d.target||b))&&(!(a===ma.start&&void 0!==f.buttons&&f.buttons>1)&&((!d.hover||!f.buttons)&&(oa||f.preventDefault(),f.calcPoint=f.points[e.ort],void c(f,d))))))},g=[];return a.split(" ").forEach(function(a){b.addEventListener(a,f,!!oa&&{passive:!0}),g.push([a,f])}),g}function G(a,b,c){var d,f,g=0===a.type.indexOf("touch"),h=0===a.type.indexOf("mouse"),i=0===a.type.indexOf("pointer");if(0===a.type.indexOf("MSPointer")&&(i=!0),g&&e.multitouch){var j=function(a){return a.target===c||c.contains(a.target)};if("touchstart"===a.type){var k=Array.prototype.filter.call(a.touches,j);if(k.length>1)return!1;d=k[0].pageX,f=k[0].pageY}else{var l=Array.prototype.find.call(a.changedTouches,j);if(!l)return!1;d=l.pageX,f=l.pageY}}else if(g){if(a.touches.length>1)return!1;d=a.changedTouches[0].pageX,f=a.changedTouches[0].pageY}return b=b||o(wa),(h||i)&&(d=a.clientX+b.x,f=a.clientY+b.y),a.pageOffset=b,a.points=[d,f],a.cursor=h||i,a}function H(a){var b=a-f(ha,e.ort),c=100*b/E();return e.dir?100-c:c}function I(a){var b=100,c=!1;return ia.forEach(function(d,e){if(!d.hasAttribute("disabled")){var f=Math.abs(qa[e]-a);f<b&&(c=e,b=f)}}),c}function J(a,b,c,d){var e=c.slice(),f=[!a,a],g=[a,!a];d=d.slice(),a&&d.reverse(),d.length>1?d.forEach(function(a,c){var d=S(e,a,e[a]+b,f[c],g[c],!1);!1===d?b=0:(b=d-e[a],e[a]=d)}):f=g=[!0];var h=!1;d.forEach(function(a,d){h=W(a,c[a]+b,f[d],g[d])||h}),h&&d.forEach(function(a){K("update",a),K("slide",a)})}function K(a,b,c){Object.keys(va).forEach(function(d){var f=d.split(".")[0];a===f&&va[d].forEach(function(a){a.call(ka,ua.map(e.format.to),b,ua.slice(),c||!1,qa.slice())})})}function L(a,b){"mouseout"===a.type&&"HTML"===a.target.nodeName&&null===a.relatedTarget&&N(a,b)}function M(a,b){if(-1===navigator.appVersion.indexOf("MSIE 9")&&0===a.buttons&&0!==b.buttonsProperty)return N(a,b);var c=(e.dir?-1:1)*(a.calcPoint-b.startCalcPoint);J(c>0,100*c/b.baseSize,b.locations,b.handleNumbers)}function N(a,b){b.handle&&(m(b.handle,e.cssClasses.active),sa-=1),b.listeners.forEach(function(a){xa.removeEventListener(a[0],a[1])}),0===sa&&(m(pa,e.cssClasses.drag),V(),a.cursor&&(ya.style.cursor="",ya.removeEventListener("selectstart",c))),b.handleNumbers.forEach(function(a){K("change",a),K("set",a),K("end",a)})}function O(a,b){var d;if(1===b.handleNumbers.length){var f=ia[b.handleNumbers[0]];if(f.hasAttribute("disabled"))return!1;d=f.children[0],sa+=1,l(d,e.cssClasses.active)}a.stopPropagation();var g=[],h=F(ma.move,xa,M,{target:a.target,handle:d,listeners:g,startCalcPoint:a.calcPoint,baseSize:E(),pageOffset:a.pageOffset,handleNumbers:b.handleNumbers,buttonsProperty:a.buttons,locations:qa.slice()}),i=F(ma.end,xa,N,{target:a.target,handle:d,listeners:g,handleNumbers:b.handleNumbers}),j=F("mouseout",xa,L,{target:a.target,handle:d,listeners:g,handleNumbers:b.handleNumbers});g.push.apply(g,h.concat(i,j)),a.cursor&&(ya.style.cursor=getComputedStyle(a.target).cursor,ia.length>1&&l(pa,e.cssClasses.drag),ya.addEventListener("selectstart",c,!1)),b.handleNumbers.forEach(function(a){K("start",a)})}function P(a){a.stopPropagation();var b=H(a.calcPoint),c=I(b);if(!1===c)return!1;e.events.snap||h(pa,e.cssClasses.tap,e.animationDuration),W(c,b,!0,!0),V(),K("slide",c,!0),K("update",c,!0),K("change",c,!0),K("set",c,!0),e.events.snap&&O(a,{handleNumbers:[c]})}function Q(a){var b=H(a.calcPoint),c=ta.getStep(b),d=ta.fromStepping(c);Object.keys(va).forEach(function(a){"hover"===a.split(".")[0]&&va[a].forEach(function(a){a.call(ka,d)})})}function R(a){a.fixed||ia.forEach(function(a,b){F(ma.start,a.children[0],O,{handleNumbers:[b]})}),a.tap&&F(ma.start,ha,P,{}),a.hover&&F(ma.move,ha,Q,{hover:!0}),a.drag&&ja.forEach(function(b,c){if(!1!==b&&0!==c&&c!==ja.length-1){var d=ia[c-1],f=ia[c],g=[b];l(b,e.cssClasses.draggable),a.fixed&&(g.push(d.children[0]),g.push(f.children[0])),g.forEach(function(a){F(ma.start,a,O,{handles:[d,f],handleNumbers:[c-1,c]})})}})}function S(a,b,c,d,f,g){return ia.length>1&&(d&&b>0&&(c=Math.max(c,a[b-1]+e.margin)),f&&b<ia.length-1&&(c=Math.min(c,a[b+1]-e.margin))),ia.length>1&&e.limit&&(d&&b>0&&(c=Math.min(c,a[b-1]+e.limit)),f&&b<ia.length-1&&(c=Math.max(c,a[b+1]-e.limit))),e.padding&&(0===b&&(c=Math.max(c,e.padding)),b===ia.length-1&&(c=Math.min(c,100-e.padding))),c=ta.getStep(c),!((c=i(c))===a[b]&&!g)&&c}function T(a){return a+"%"}function U(a,b){qa[a]=b,ua[a]=ta.fromStepping(b);var c=function(){ia[a].style[e.style]=T(b),X(a),X(a+1)};window.requestAnimationFrame&&e.useRequestAnimationFrame?window.requestAnimationFrame(c):c()}function V(){ra.forEach(function(a){var b=qa[a]>50?-1:1,c=3+(ia.length+b*a);ia[a].childNodes[0].style.zIndex=c})}function W(a,b,c,d){return!1!==(b=S(qa,a,b,c,d,!1))&&(U(a,b),!0)}function X(a){if(ja[a]){var b=0,c=100;0!==a&&(b=qa[a-1]),a!==ja.length-1&&(c=qa[a]),ja[a].style[e.style]=T(b),ja[a].style[e.styleOposite]=T(100-c)}}function Z(a,b){null!==a&&!1!==a&&("number"==typeof a&&(a=String(a)),!1===(a=e.format.from(a))||isNaN(a)||W(b,ta.toStepping(a),!1,!1))}function $(a,b){var c=j(a),d=void 0===qa[0];b=void 0===b||!!b,c.forEach(Z),e.animate&&!d&&h(pa,e.cssClasses.tap,e.animationDuration),ra.forEach(function(a){W(a,qa[a],!0,!1)}),V(),ra.forEach(function(a){K("update",a),null!==c[a]&&b&&K("set",a)})}function aa(a){$(e.start,a)}function ba(){var a=ua.map(e.format.to);return 1===a.length?a[0]:a}function ca(){for(var a in e.cssClasses)e.cssClasses.hasOwnProperty(a)&&m(pa,e.cssClasses[a]);for(;pa.firstChild;)pa.removeChild(pa.firstChild);delete pa.noUiSlider}function da(){return qa.map(function(a,b){var c=ta.getNearbySteps(a),d=ua[b],e=c.thisStep.step,f=null;!1!==e&&d+e>c.stepAfter.startValue&&(e=c.stepAfter.startValue-d),f=d>c.thisStep.startValue?c.thisStep.step:!1!==c.stepBefore.step&&d-c.stepBefore.highestStep,100===a?e=null:0===a&&(f=null);var g=ta.countStepDecimals();return null!==e&&!1!==e&&(e=Number(e.toFixed(g))),null!==f&&!1!==f&&(f=Number(f.toFixed(g))),[f,e]})}function ea(a,b){va[a]=va[a]||[],va[a].push(b),"update"===a.split(".")[0]&&ia.forEach(function(a,b){K("update",b)})}function fa(a){var b=a&&a.split(".")[0],c=b&&a.substring(b.length);Object.keys(va).forEach(function(a){var d=a.split(".")[0],e=a.substring(d.length);b&&b!==d||c&&c!==e||delete va[a]})}function ga(a,b){var c=ba(),d=["margin","limit","padding","range","animate","snap","step","format"];d.forEach(function(b){void 0!==a[b]&&(g[b]=a[b])});var f=Y(g);d.forEach(function(b){void 0!==a[b]&&(e[b]=f[b])}),ta=f.spectrum,e.margin=f.margin,e.limit=f.limit,e.padding=f.padding,e.pips&&D(e.pips),qa=[],$(a.start||c,b)}var ha,ia,ja,ka,la,ma=p(),na=r(),oa=na&&q(),pa=a,qa=[],ra=[],sa=0,ta=e.spectrum,ua=[],va={},wa=a.ownerDocument,xa=wa.documentElement,ya=wa.body;if(pa.noUiSlider)throw new Error("noUiSlider ("+_+"): Slider was already initialized.");return v(pa),u(e.connect,ha),ka={destroy:ca,steps:da,on:ea,off:fa,get:ba,set:$,reset:aa,__moveHandles:function(a,b,c){J(a,b,qa,c)},options:g,updateOptions:ga,target:pa,removePips:C,pips:D},R(e.events),$(e.start),e.pips&&D(e.pips),e.tooltips&&x(),y(),ka}function $(a,b){if(!a||!a.nodeName)throw new Error("noUiSlider ("+_+"): create requires a single element, got: "+a);var c=Y(b,a),d=Z(a,c,b);return a.noUiSlider=d,d}var _="10.1.0";C.prototype.getMargin=function(a){var b=this.xNumSteps[0];if(b&&a/b%1!=0)throw new Error("noUiSlider ("+_+"): 'limit', 'margin' and 'padding' must be divisible by step.");return 2===this.xPct.length&&t(this.xVal,a)},C.prototype.toStepping=function(a){return a=x(this.xVal,this.xPct,a)},C.prototype.fromStepping=function(a){return y(this.xVal,this.xPct,a)},C.prototype.getStep=function(a){return a=z(this.xPct,this.xSteps,this.snap,a)},C.prototype.getNearbySteps=function(a){var b=w(a,this.xPct);return{stepBefore:{startValue:this.xVal[b-2],step:this.xNumSteps[b-2],highestStep:this.xHighestCompleteStep[b-2]},thisStep:{startValue:this.xVal[b-1],step:this.xNumSteps[b-1],highestStep:this.xHighestCompleteStep[b-1]},stepAfter:{startValue:this.xVal[b-0],step:this.xNumSteps[b-0],highestStep:this.xHighestCompleteStep[b-0]}}},C.prototype.countStepDecimals=function(){var a=this.xNumSteps.map(k);return Math.max.apply(null,a)},C.prototype.convert=function(a){return this.getStep(this.toStepping(a))};var aa={to:function(a){return void 0!==a&&a.toFixed(2)},from:Number};return{version:_,create:$}});
(function (factory) {

    if ( typeof define === 'function' && define.amd ) {

        // AMD. Register as an anonymous module.
        define([], factory);

    } else if ( typeof exports === 'object' ) {

        // Node/CommonJS
        module.exports = factory();

    } else {

        // Browser globals
        window.wNumb = factory();
    }

}(function(){

	'use strict';

var FormatOptions = [
	'decimals',
	'thousand',
	'mark',
	'prefix',
	'suffix',
	'encoder',
	'decoder',
	'negativeBefore',
	'negative',
	'edit',
	'undo'
];

// General

	// Reverse a string
	function strReverse ( a ) {
		return a.split('').reverse().join('');
	}

	// Check if a string starts with a specified prefix.
	function strStartsWith ( input, match ) {
		return input.substring(0, match.length) === match;
	}

	// Check is a string ends in a specified suffix.
	function strEndsWith ( input, match ) {
		return input.slice(-1 * match.length) === match;
	}

	// Throw an error if formatting options are incompatible.
	function throwEqualError( F, a, b ) {
		if ( (F[a] || F[b]) && (F[a] === F[b]) ) {
			throw new Error(a);
		}
	}

	// Check if a number is finite and not NaN
	function isValidNumber ( input ) {
		return typeof input === 'number' && isFinite( input );
	}

	// Provide rounding-accurate toFixed method.
	// Borrowed: http://stackoverflow.com/a/21323330/775265
	function toFixed ( value, exp ) {
		value = value.toString().split('e');
		value = Math.round(+(value[0] + 'e' + (value[1] ? (+value[1] + exp) : exp)));
		value = value.toString().split('e');
		return (+(value[0] + 'e' + (value[1] ? (+value[1] - exp) : -exp))).toFixed(exp);
	}


// Formatting

	// Accept a number as input, output formatted string.
	function formatTo ( decimals, thousand, mark, prefix, suffix, encoder, decoder, negativeBefore, negative, edit, undo, input ) {

		var originalInput = input, inputIsNegative, inputPieces, inputBase, inputDecimals = '', output = '';

		// Apply user encoder to the input.
		// Expected outcome: number.
		if ( encoder ) {
			input = encoder(input);
		}

		// Stop if no valid number was provided, the number is infinite or NaN.
		if ( !isValidNumber(input) ) {
			return false;
		}

		// Rounding away decimals might cause a value of -0
		// when using very small ranges. Remove those cases.
		if ( decimals !== false && parseFloat(input.toFixed(decimals)) === 0 ) {
			input = 0;
		}

		// Formatting is done on absolute numbers,
		// decorated by an optional negative symbol.
		if ( input < 0 ) {
			inputIsNegative = true;
			input = Math.abs(input);
		}

		// Reduce the number of decimals to the specified option.
		if ( decimals !== false ) {
			input = toFixed( input, decimals );
		}

		// Transform the number into a string, so it can be split.
		input = input.toString();

		// Break the number on the decimal separator.
		if ( input.indexOf('.') !== -1 ) {
			inputPieces = input.split('.');

			inputBase = inputPieces[0];

			if ( mark ) {
				inputDecimals = mark + inputPieces[1];
			}

		} else {

		// If it isn't split, the entire number will do.
			inputBase = input;
		}

		// Group numbers in sets of three.
		if ( thousand ) {
			inputBase = strReverse(inputBase).match(/.{1,3}/g);
			inputBase = strReverse(inputBase.join( strReverse( thousand ) ));
		}

		// If the number is negative, prefix with negation symbol.
		if ( inputIsNegative && negativeBefore ) {
			output += negativeBefore;
		}

		// Prefix the number
		if ( prefix ) {
			output += prefix;
		}

		// Normal negative option comes after the prefix. Defaults to '-'.
		if ( inputIsNegative && negative ) {
			output += negative;
		}

		// Append the actual number.
		output += inputBase;
		output += inputDecimals;

		// Apply the suffix.
		if ( suffix ) {
			output += suffix;
		}

		// Run the output through a user-specified post-formatter.
		if ( edit ) {
			output = edit ( output, originalInput );
		}

		// All done.
		return output;
	}

	// Accept a sting as input, output decoded number.
	function formatFrom ( decimals, thousand, mark, prefix, suffix, encoder, decoder, negativeBefore, negative, edit, undo, input ) {

		var originalInput = input, inputIsNegative, output = '';

		// User defined pre-decoder. Result must be a non empty string.
		if ( undo ) {
			input = undo(input);
		}

		// Test the input. Can't be empty.
		if ( !input || typeof input !== 'string' ) {
			return false;
		}

		// If the string starts with the negativeBefore value: remove it.
		// Remember is was there, the number is negative.
		if ( negativeBefore && strStartsWith(input, negativeBefore) ) {
			input = input.replace(negativeBefore, '');
			inputIsNegative = true;
		}

		// Repeat the same procedure for the prefix.
		if ( prefix && strStartsWith(input, prefix) ) {
			input = input.replace(prefix, '');
		}

		// And again for negative.
		if ( negative && strStartsWith(input, negative) ) {
			input = input.replace(negative, '');
			inputIsNegative = true;
		}

		// Remove the suffix.
		// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/String/slice
		if ( suffix && strEndsWith(input, suffix) ) {
			input = input.slice(0, -1 * suffix.length);
		}

		// Remove the thousand grouping.
		if ( thousand ) {
			input = input.split(thousand).join('');
		}

		// Set the decimal separator back to period.
		if ( mark ) {
			input = input.replace(mark, '.');
		}

		// Prepend the negative symbol.
		if ( inputIsNegative ) {
			output += '-';
		}

		// Add the number
		output += input;

		// Trim all non-numeric characters (allow '.' and '-');
		output = output.replace(/[^0-9\.\-.]/g, '');

		// The value contains no parse-able number.
		if ( output === '' ) {
			return false;
		}

		// Covert to number.
		output = Number(output);

		// Run the user-specified post-decoder.
		if ( decoder ) {
			output = decoder(output);
		}

		// Check is the output is valid, otherwise: return false.
		if ( !isValidNumber(output) ) {
			return false;
		}

		return output;
	}


// Framework

	// Validate formatting options
	function validate ( inputOptions ) {

		var i, optionName, optionValue,
			filteredOptions = {};

		if ( inputOptions['suffix'] === undefined ) {
			inputOptions['suffix'] = inputOptions['postfix'];
		}

		for ( i = 0; i < FormatOptions.length; i+=1 ) {

			optionName = FormatOptions[i];
			optionValue = inputOptions[optionName];

			if ( optionValue === undefined ) {

				// Only default if negativeBefore isn't set.
				if ( optionName === 'negative' && !filteredOptions.negativeBefore ) {
					filteredOptions[optionName] = '-';
				// Don't set a default for mark when 'thousand' is set.
				} else if ( optionName === 'mark' && filteredOptions.thousand !== '.' ) {
					filteredOptions[optionName] = '.';
				} else {
					filteredOptions[optionName] = false;
				}

			// Floating points in JS are stable up to 7 decimals.
			} else if ( optionName === 'decimals' ) {
				if ( optionValue >= 0 && optionValue < 8 ) {
					filteredOptions[optionName] = optionValue;
				} else {
					throw new Error(optionName);
				}

			// These options, when provided, must be functions.
			} else if ( optionName === 'encoder' || optionName === 'decoder' || optionName === 'edit' || optionName === 'undo' ) {
				if ( typeof optionValue === 'function' ) {
					filteredOptions[optionName] = optionValue;
				} else {
					throw new Error(optionName);
				}

			// Other options are strings.
			} else {

				if ( typeof optionValue === 'string' ) {
					filteredOptions[optionName] = optionValue;
				} else {
					throw new Error(optionName);
				}
			}
		}

		// Some values can't be extracted from a
		// string if certain combinations are present.
		throwEqualError(filteredOptions, 'mark', 'thousand');
		throwEqualError(filteredOptions, 'prefix', 'negative');
		throwEqualError(filteredOptions, 'prefix', 'negativeBefore');

		return filteredOptions;
	}

	// Pass all options as function arguments
	function passAll ( options, method, input ) {
		var i, args = [];

		// Add all options in order of FormatOptions
		for ( i = 0; i < FormatOptions.length; i+=1 ) {
			args.push(options[FormatOptions[i]]);
		}

		// Append the input, then call the method, presenting all
		// options as arguments.
		args.push(input);
		return method.apply('', args);
	}

	function wNumb ( options ) {

		if ( !(this instanceof wNumb) ) {
			return new wNumb ( options );
		}

		if ( typeof options !== "object" ) {
			return;
		}

		options = validate(options);

		// Call 'formatTo' with proper arguments.
		this.to = function ( input ) {
			return passAll(options, formatTo, input);
		};

		// Call 'formatFrom' with proper arguments.
		this.from = function ( input ) {
			return passAll(options, formatFrom, input);
		};
	}

	return wNumb;

}));
