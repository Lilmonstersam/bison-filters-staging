$("document").ready(function () {

    var elements = getQueryString()["el"];
    var aids = getQueryString()["aid"];
    var gids = getQueryString()["gid"];
    var guid = getQueryString()["guid"];

    var defaultpage = normalizeDefaultPage(getQueryString()["dfp"]);

    var pathArray = window.location.pathname.split('/');

    updateAttributeUrls(aids, gids, elements, guid);

    if (aids != null) {

        var counter = 0;
        var size = $(".selected-attributes").length;
        var selectedFilterChips = $("#selected-filter-chips");
        var resultsHeader = $(".grid-body.products .entity-header");

        // Attribute result pages can use different entity XML packages. Build the
        // chip container here so every category template gets the same UI.
        if (resultsHeader.length > 0) {
            resultsHeader.contents().filter(function () {
                return this.nodeType === 3 && $.trim(this.nodeValue).length > 0;
            }).remove();
        }

        if (selectedFilterChips.length === 0) {
            selectedFilterChips = $("<div id='selected-filter-chips' class='selected-filter-chips' aria-label='Selected filters'></div>");

            if (resultsHeader.length > 0) {
                resultsHeader.append(selectedFilterChips);
            } else {
                var resultsGridHeader = $(".grid-body.products .header");
                if (resultsGridHeader.length > 0) {
                    selectedFilterChips.insertBefore(resultsGridHeader.first());
                }
            }
        }

        selectedFilterChips.empty();

        $(".selected-attributes").each(function () {

            var thisId = $(this).attr("id");
            thisId = thisId.split("::");

            var myAttributeId = thisId[1];


            $(this).addClass("selected-" + counter);
            $(this).attr("onclick", "removeThisSelection(" + myAttributeId + ", " + counter + ")");

            if (selectedFilterChips.length > 0) {
                var label = $.trim($(this).find(".attribute-filter-label").text());
                var chip = $("<button type='button'></button>");
                chip.addClass("selected-filter-chip");
                chip.attr("aria-label", "Remove filter " + label);
                chip.attr("data-attribute-id", myAttributeId);
                chip.attr("data-selection-index", counter);
                chip.append($("<span></span>").addClass("selected-filter-chip-label").text(label));
                chip.append($("<span aria-hidden='true'>&#215;</span>").addClass("selected-filter-chip-remove"));
                chip.click(function () {
                    var button = $(this);
                    var selectionIndex = parseInt(button.attr("data-selection-index"), 10);
                    var selectedOption = $(".selected-" + selectionIndex);
                    selectedOption.addClass("attribute-selection-pending-removal");
                    selectedOption.find("a[role='checkbox']").attr("aria-checked", "false");
                    button.attr("disabled", "disabled");
                    removeThisSelection(button.attr("data-attribute-id"), selectionIndex);
                });
                selectedFilterChips.append(chip);
            }

            counter++;

        });


        if (counter == size && size > 1) {

            $("#remove-all").attr("href", defaultpage + ".aspx");

        } else {

            $("#remove-all").css("display", "none");
        }

        if (selectedFilterChips.children().length == 0) {
            selectedFilterChips.hide();
        }


    } else {

        $("#selections").css("display", "none");
    }


    var items = $(".attributes a").length;

    if (items == 0) {

        $("#attributes-listing").css("display", "none");

    }

});


function updateAttributeUrls(aids, gids, elements, guids) {

    var attributeIds = "";
    var _gids = "";
    var _guids = "";
    var appendToThisIndex = "";
    var indexes = "";
    var defaultpage = "";
    var imProduct = "";

    if (aids != null) {

        attributeIds = "-" + aids;
        _gids = "-" + gids;
        _guids = "_" + guids;

        defaultpage = normalizeDefaultPage(getQueryString()["dfp"]);

    } else {
        var url = window.location.pathname;
        var pageQuery = url.substring(url.lastIndexOf('/') + 1);
        var page = pageQuery.split('?')[0];

        //var pathname = location.pathname.slice(1);


        var activeAspx = page;
        activeBaseAspx = activeAspx;
        defaultpage = activeAspx.split(".");
        defaultpage = defaultpage[0];

        imProduct = defaultpage.split("-");
        imProduct = imProduct[0];

    }


    var gid = "";
    var guid = "";
    var _id = "";
    var aid = "";

    $(".attributes a").each(function () {

        var aspx = $(this).attr("href");
        var thisId = $(this).attr("id");

        var parent = thisId.split("#");

        if (parent[0] != "parent" && parent[0] != "selected") {

            _id = thisId.split("::");
            gid = _id[1];
            guid = _id[2];

            aid = aspx.split("-");

            var thisElementIndex = $(".attributes a").index(this);

            if (elements != null) {

                appendToThisIndex = "-" + elements;
            }
            var newUrl = aspx;

            if (imProduct == "p") {

                defaultpage = getDefaultPageIfProduct(aspx);

            }

            newUrl += "&aid=" + aid[1] + attributeIds;
            newUrl += "&gid=" + gid + _gids;
            newUrl += "&guid=" + guid + _guids;
            newUrl += "&el=" + thisElementIndex + appendToThisIndex;
            newUrl += "&dfp=" + defaultpage;



            $(this).attr("href", newUrl);
            $(this).addClass("attribute-a-" + thisElementIndex);



        } else {

            var thisElementIndex = $(".attributes a").index(this);
            $(this).addClass("attribute-a-" + thisElementIndex);


        }

    });


}

function getDefaultPageIfProduct(aspx) {

    var defaultpage = "";

    var urlParam = aspx.split("?");
    urlParam = urlParam[1];
    urlParam = urlParam.split("&");

    var eName = urlParam[1];
    eName = eName.split("=");
    eName = eName[1];

    var atr = urlParam[2];
    atr = atr.split("=");
    atr = atr[1];

    if (eName == "Category") {

        eName = "c";

    } else {

        eName = "d";
    }

    defaultpage = normalizeDefaultPage(eName + "-" + atr);

    return defaultpage;
}

function removeThisSelection(attribute, index) {
    var query = getQueryString();
    var selections = query["aid"] ? query["aid"].split("-") : [];
    var gids = query["gid"] ? query["gid"].split("-") : [];
    var guids = query["guid"] ? query["guid"].split("_") : [];
    var elements = query["el"] ? query["el"].split("-") : [];
    var attributeId = String(attribute);
    var removeIndex = selections.indexOf(attributeId);

    // The attribute id is authoritative. Keep the DOM index only as a fallback
    // for older links whose query string does not contain the selected id.
    if (removeIndex < 0 && index >= 0 && index < selections.length) {
        removeIndex = index;
    }

    if (removeIndex < 0) {
        return;
    }

    var remainingSelections = [];
    var remainingGids = [];
    var remainingGuids = [];
    var remainingElements = [];

    for (var i = 0; i < selections.length; i++) {
        if (i != removeIndex) {
            remainingSelections.push(selections[i]);
            remainingGids.push(gids[i] || "");
            remainingGuids.push(guids[i] || "");
            remainingElements.push(elements[i] || "");
        }
    }

    var defaultpage = normalizeDefaultPage(query["dfp"] || "");
    var defaultParts = defaultpage.split("/");
    var defaultFile = defaultParts.pop();
    var pagePrefix = defaultParts.length > 0 ? defaultParts.join("/") + "/" : "";
    var landingPage = pagePrefix + defaultFile + ".aspx";

    if (remainingSelections.length > 0) {
        var nextAttributeId = remainingSelections[0];
        var nextAttributeSlug = "filter";

        $(".selected-attributes").each(function () {
            var idParts = ($(this).attr("id") || "").split("::");
            if (idParts.length > 2 && idParts[1] == nextAttributeId) {
                nextAttributeSlug = idParts[2];
                return false;
            }
        });

        var queryString = "?EntityID=" + query["EntityID"] + "&eid=" + query["eid"] + "&EntityName=" + query["EntityName"];
        queryString += "&aid=" + remainingSelections.join("-");
        queryString += "&gid=" + remainingGids.join("-");
        queryString += "&guid=" + remainingGuids.join("_");
        queryString += "&el=" + remainingElements.join("-");
        queryString += "&dfp=" + defaultpage;

        landingPage = pagePrefix + "a-" + nextAttributeId + "-" + nextAttributeSlug + ".aspx" + queryString;
    }

    window.setTimeout(function () {
        window.location = landingPage;
    }, 50);
}

function normalizeDefaultPage(defaultpage) {
    if (!defaultpage) {
        return "";
    }

    var normalized = String(defaultpage).replace(/\+/g, " ");

    try {
        normalized = decodeURIComponent(normalized);
    } catch (error) {
        // Keep the original query-string value if it contains invalid escaping.
    }

    return normalized
        .replace(/\+/g, "-")
        .replace(/\s+/g, "-")
        .replace(/-+/g, "-")
        .replace(/^-|-$/g, "");
}


function getQueryString() {

    var vars = [], hash;
    var hashes = window.location.href.slice(window.location.href.indexOf('?') + 1).split('&');

    for (var i = 0; i < hashes.length; i++) {

        hash = hashes[i].split('=');
        vars.push(hash[0]);
        vars[hash[0]] = hash[1];

    }
    return vars;
}
