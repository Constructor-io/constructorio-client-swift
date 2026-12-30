//
//  ConstructorIO.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import Foundation

public typealias AutocompleteQueryCompletionHandler = (AutocompleteTaskResponse) -> Void
public typealias SearchQueryCompletionHandler = (SearchTaskResponse) -> Void
public typealias BrowseQueryCompletionHandler = (BrowseTaskResponse) -> Void
public typealias BrowseFacetsQueryCompletionHandler = (BrowseFacetsTaskResponse) -> Void
public typealias BrowseFacetOptionsQueryCompletionHandler = (BrowseFacetOptionsTaskResponse) -> Void
public typealias RecommendationsQueryCompletionHandler = (RecommendationsTaskResponse) -> Void
public typealias TrackingCompletionHandler = (TrackingTaskResponse) -> Void
public typealias QuizQuestionQueryCompletionHandler = (QuizQuestionTaskResponse) -> Void
public typealias QuizResultsQueryCompletionHandler = (QuizResultsTaskResponse) -> Void

// swiftlint:disable type_body_length file_length

/**
 The main class to be used for getting autocomplete results and tracking behavioural data.
 */
public class ConstructorIO: CIOSessionManagerDelegate {

    public var config: ConstructorIOConfig {
        didSet {
            if self.config.debugMode != oldValue.debugMode {
                CIODebugOverlay.shared.setDebugMode(self.config.debugMode, for: ObjectIdentifier(self))
            }
        }
    }

    public static var logger: CIOLogger = CIOPrintLogger()

    private let networkClient: NetworkClient

    private let debugRecorder = CIODebugRecorder()
    
    private var clientIdLoader: ClientIdLoader = CIOClientIdLoader()

    public var sessionManager: SessionManager

    public var clientID: String?

    public var userID: String?

    public var autocompleteParser: AbstractAutocompleteResponseParser = DependencyContainer.sharedInstance.autocompleteResponseParser()
    var searchParser: AbstractSearchResponseParser = DependencyContainer.sharedInstance.searchResponseParser()
    var browseParser: AbstractBrowseResponseParser = DependencyContainer.sharedInstance.browseResponseParser()
    var browseFacetsParser: AbstractBrowseFacetsResponseParser = DependencyContainer.sharedInstance.browseFacetsResponseParser()
    var browseFacetOptionsParser: AbstractBrowseFacetOptionsResponseParser = DependencyContainer.sharedInstance.browseFacetOptionsResponseParser()
    var recommendationsParser: AbstractRecommendationsResponseParser = DependencyContainer.sharedInstance.recommendationsResponseParser()
    var quizQuestionParser: AbstractQuizQuestionResponseParser = DependencyContainer.sharedInstance.quizQuestionResponseParser()
    var quizResultsParser: AbstractQuizResultsResponseParser = DependencyContainer.sharedInstance.quizResultsResponseParser()

    public var sessionID: Int {
        get {
            return self.sessionManager.getSessionWithIncrement()
        }

        set (newID) {
            self.sessionManager.setSessionID(id: newID)
        }
    }

    /**
     Initializes a ConstructorIO Client
     
     - Parameters:
        - config: A configuration object containing the API Key, Test Cell Information, Segments, etc.
     
     ### Usage Example: ###
     ```
     /// Create the client config
     let config = ConstructorIOConfig(
        apiKey: "YOUR API KEY",
        resultCount: AutocompleteResultCount(numResultsForSection: ["Search Suggestions" : 3, "Products" : 0]),
     )
     
     /// Create the client instance
     let constructorIO = ConstructorIO(config: config)
     ```
     */
    public init(config: ConstructorIOConfig) {
        self.config = config

        self.clientID = clientIdLoader.loadClientId();
        self.sessionManager = DependencyContainer.sharedInstance.sessionManager()
        self.networkClient = DependencyContainer.sharedInstance.networkClient()

        // Before the session manager is set up, as that can already send an event
        self.debugRecorder.addListener(CIODebugEventFeed.shared)

        self.sessionManager.delegate = self
        self.sessionManager.setup()

        if config.debugMode {
            CIODebugOverlay.shared.setDebugMode(true, for: ObjectIdentifier(self))
        }
    }

    deinit {
        if self.config.debugMode {
            CIODebugOverlay.shared.setDebugMode(false, for: ObjectIdentifier(self))
        }
    }

    /**
     Get autocomplete suggestions for a query.

     - Parameters:
        - query: The query object, consisting of the query to autocomplete on and additional options.
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     let autocompleteQuery = CIOAutocompleteQuery(query: "apple", numResults: 5, numResultsForSection: ["Products": 6, "Search Suggestions": 8])
     
     constructorIO.autocomplete(forQuery: autocompleteQuery) { response in
        let data = response.data!
        let error = response.error!
     }
     ```
     */
    public func autocomplete(forQuery query: CIOAutocompleteQuery, completionHandler: @escaping AutocompleteQueryCompletionHandler) {
        let request = self.buildRequest(data: query)
        executeAutocomplete(request, completionHandler: completionHandler)
    }

    /**
     Get search results for a query.

     - Parameters:
        - query: The query object, consisting of the query to search for and additional options.
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     let facetFilters = [(key: "Nutrition", value: "Organic"),
                         (key: "Nutrition", value: "Natural"),
                         (key: "Brand", value: "Kraft Foods")]

     let searchQuery = CIOSearchQuery(query: "red", filters: CIOQueryFilters(groupFilter: nil, facetFilters: facetFilters), page: 1, perPage: 30, section: "Products")
     
     constructorIO.search(forQuery: searchQuery) { response in
        let data = response.data!
        let error = response.error!
     }
     ```
     */
    public func search(forQuery query: CIOSearchQuery, completionHandler: @escaping SearchQueryCompletionHandler) {
        let request = self.buildRequest(data: query)
        executeSearch(request, completionHandler: completionHandler)
    }

    /**
     Get browse results for a query.

     - Parameters:
        - query: The query object, consisting of the query to browse for and additional options.
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     let facetFilters = [(key: "Nutrition", value: "Organic"),
                         (key: "Nutrition", value: "Natural"),
                         (key: "Brand", value: "Kraft Foods")]

     let browseQuery = CIOBrowseQuery(filterName: "group_id", filterValue: "sales", filters: CIOQueryFilters(groupFilter: nil, facetFilters: facetFilters), page: 1, perPage: 30, section: "Products")
     
     constructorIO.browse(forQuery: browseQuery) { response in
        let data = response.data!
        let error = response.error!
     }
     ```
     */
    public func browse(forQuery query: CIOBrowseQuery, completionHandler: @escaping BrowseQueryCompletionHandler) {
        let request = self.buildRequest(data: query)
        executeBrowse(request, completionHandler: completionHandler)
    }

    /**
     Get browse items results for a query.

     - Parameters:
        - query: The query object, consisting of the query to browse items for and additional options.
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     let facetFilters = [(key: "Nutrition", value: "Organic"),
                         (key: "Nutrition", value: "Natural"),
                         (key: "Brand", value: "Kraft Foods")]

     let browseItemsQuery = CIOBrowseItemsQuery(ids: ["123", "123"], filters: CIOQueryFilters(groupFilter: nil, facetFilters: facetFilters), page: 1, perPage: 30, section: "Products")
     
     constructorIO.browseItems(forQuery: browseItemsQuery) { response in
        let data = response.data!
        let error = response.error!
     }
     ```
     */
    public func browseItems(forQuery query: CIOBrowseItemsQuery, completionHandler: @escaping BrowseQueryCompletionHandler) {
        let request = self.buildRequest(data: query)
        executeBrowse(request, completionHandler: completionHandler)
    }

    /**
     Get browse groups results for a query.

     - Parameters:
        - query: The query object, consisting of the query to browse groups for and additional options.
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     let browseGroupsQuery = CIOBrowseGroupsQuery(
        groupId: "group_1",
        section: "Products",
        groupsMaxDepth: 5
     )

     constructorIO.browseGroups(forQuery: browseGroupsQuery) { response in
         let data = response.data!
         let error = response.error!
     }
     ```
     */
    public func browseGroups(forQuery query: CIOBrowseGroupsQuery, completionHandler: @escaping BrowseQueryCompletionHandler) {
        let request = self.buildRequest(data: query)
        executeBrowse(request, completionHandler: completionHandler)
    }

    /**
     Get browse facets results for a query.

     - Parameters:
        - query: The query object, consisting of the query to browse facets for and additional options.
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     let browseFacetsQuery = CIOBrowseFacetsQuery(page: 1, perPage: 10, showHiddenFacets: true)

     constructorIO.browseFacets(forQuery: browseFacetsQuery) { response in
        let data = response.data!
        let error = response.error!
     }
     ```
     */
    public func browseFacets(forQuery query: CIOBrowseFacetsQuery, completionHandler: @escaping BrowseFacetsQueryCompletionHandler) {
        let request = self.buildRequest(data: query)
        executeBrowseFacets(request, completionHandler: completionHandler)
    }

    /**
     Get browse facet options results for a query.

     - Parameters:
        - query: The query object, consisting of the query to browse facet options for and additional options.
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     let browseFacetOptionsQuery = CIOBrowseFacetOptionsQuery(facetName: "price", showHiddenFacets: true)

     constructorIO.browseFacetOptions(forQuery: browseFacetOptionsQuery) { response in
        let data = response.data!
        let error = response.error!
     }
     ```
     */
    public func browseFacetOptions(forQuery query: CIOBrowseFacetOptionsQuery, completionHandler: @escaping BrowseFacetOptionsQueryCompletionHandler) {
        let request = self.buildRequest(data: query)
        executeBrowseFacetOptions(request, completionHandler: completionHandler)
    }

    /**
     Get recommendation results for a query.
    
     - Parameters:
        - query: The query object, consisting of the query to get recommendations for and additional options.
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     let recommendationsQuery = CIORecommendationsQuery(podID: "pod_name", itemID: "item_id", numResults: 5, section: "Products")
     
     constructorIO.recommendations(forQuery: recommendationsQuery) { response in
        let data = response.data!
        let error = response.error!
     }
     ```
     */
    public func recommendations(forQuery query: CIORecommendationsQuery, completionHandler: @escaping RecommendationsQueryCompletionHandler) {
        let request = self.buildRequest(data: query)
        executeRecommendations(request, completionHandler: completionHandler)
    }

    /**
     Get Quiz question for a query.
    
     - Parameters:
        - query: The CIOQuizQuery object required to get the next quiz question.
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     let quizQuestionQuery = CIOQuizQuery(quizID: "123", answers: [["1"], ["1", "2"]], quizVersionID: "some-version-id", quizSessionID: "some-session-id")

     constructorIO.getQuizNextQuestion(forQuery: quizQuestionQuery) { response in
        let data = response.data!
        let error = response.error!
     }
     ```
     */
    public func getQuizNextQuestion(forQuery query: CIOQuizQuery, completionHandler: @escaping  QuizQuestionQueryCompletionHandler) {
        let request = self.buildQuizRequest(data: query, finalize: false)
        executeGetQuizNextQuestion(request, completionHandler: completionHandler)
    }

    /**
     Get Quiz results for a query.
    
     - Parameters:
        - query: The CIOQuizQuery object required to get the quiz results.
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     let quizResultsQuery = CIOQuizQuery(quizID: "123", answers: [["1"], ["1", "2"]], quizVersionID: "some-version-id", quizSessionID: "some-session-id")
     
     constructorIO.getQuizResults(forQuery: quizResultsQuery) { response in
        let data = response.data!
        let error = response.error!
     }
     ```
     */
    public func getQuizResults(forQuery query: CIOQuizQuery, completionHandler: @escaping  QuizResultsQueryCompletionHandler) {
        let request = self.buildQuizRequest(data: query, finalize: true)
        executeGetQuizResults(request, completionHandler: completionHandler)
    }

    /**
     Track when a user focuses on a search input element

     - Parameters:
        - searchTerm: The pre-existing text in the search input element (if present)
        - completionHandler: The callback to execute on completion.
     
     ### Usage Example: ###
     ```
     constructorIO.trackInputFocus(searchTerm: "apple")
     ```
     */
    public func trackInputFocus(searchTerm: String, completionHandler: TrackingCompletionHandler? = nil) {
        let data = CIOTrackInputFocusData(searchTerm: searchTerm)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .inputFocus, completionHandler: completionHandler)
    }

    /**
     Track when a user views a media impression (display ad)

     - Parameters:
        - bannerAdId: The banner ad ID
        - placementId: The placement ID
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackMediaImpressionView(bannerAdId: "abc123", placementId: "home")
     ```
     */
    public func trackMediaImpressionView(bannerAdId: String, placementId: String, completionHandler: TrackingCompletionHandler? = nil) {
        let data = CIOTrackMediaImpressionData(bannerAdId: bannerAdId, placementId: placementId, action: .view)
        let request = self.buildMediaRequest(data: data)
        executeTracking(request, event: .mediaImpressionView, completionHandler: completionHandler)
    }

    /**
     Track when a user clicks a media impression (display ad)

     - Parameters:
        - bannerAdId: The banner ad ID
        - placementId: The placement ID
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackMediaImpressionClick(bannerAdId: "abc123", placementId: "home")
     ```
     */
    public func trackMediaImpressionClick(bannerAdId: String, placementId: String, completionHandler: TrackingCompletionHandler? = nil) {
        let data = CIOTrackMediaImpressionData(bannerAdId: bannerAdId, placementId: placementId, action: .click)
        let request = self.buildMediaRequest(data: data)
        executeTracking(request, event: .mediaImpressionClick, completionHandler: completionHandler)
    }

    /**
     Track when items are viewably impressed per MRC guidelines (50% visible for 1 second)

     - Parameters:
        - items: The list of items that were impressed
        - searchTerm: Optional search term associated with the impression
        - filterName: Optional filter name associated with the impression
        - filterValue: Optional filter value associated with the impression
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackResultsImpressionView(
         items: [CIOItem(customerID: "item-123", itemName: "Blue Widget")],
         searchTerm: "widget"
     )
     ```
     */
    public func trackResultsImpressionView(
        items: [CIOItem],
        searchTerm: String? = nil,
        filterName: String? = nil,
        filterValue: String? = nil,
        completionHandler: TrackingCompletionHandler? = nil
    ) {
        guard !items.isEmpty else { return }
        let data = CIOTrackResultsImpressionViewData(items: items, searchTerm: searchTerm, filterName: filterName, filterValue: filterValue)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .resultsImpressionView, completionHandler: completionHandler)
    }

    /**
     Track when a user selects (clicks, or navigates to via keyboard) a result that appears within autocomplete

     - Parameters:
        - searchTerm: The term that the user selected
        - originalQuery: The current text in the input field
        - sectionName: The name of the autocomplete section the term came from (usually "Search Suggestions")
        - group: The group to search within. Only required if searching within a group, i.e. "Pumpkin in Canned Goods"
        - resultID: Identifier of result set
        - itemID: The ID of the item that was selected
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackAutocompleteSelect(searchTerm: "toothpicks", originalQuery: "tooth", sectionName: "Search Suggestions", group: CIOGroup(displayName: "Dental Health", groupID: "dental-92dk2", path: "health-2911e/dental-92dk2"), resultID: "179b8a0e-3799-4a31-be87-127b06871de2", itemID: "1a2b3c")
     ```
     */
    public func trackAutocompleteSelect(searchTerm: String, originalQuery: String, sectionName: String, group: CIOGroup? = nil, resultID: String? = nil, itemID: String? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let data = CIOTrackAutocompleteSelectData(searchTerm: searchTerm, originalQuery: originalQuery, sectionName: sectionName, group: group, resultID: resultID, itemID: itemID)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .autocompleteSelect, completionHandler: completionHandler)
    }

    /**
     Track when a user submits a search (pressing enter within input element, or clicking submit element)

     - Parameters:
        - searchTerm: The term that the user searched for
        - originalQuery: The current text in the input field
        - group: The group to search within. Only required if searching within a group, i.e. "Pumpkin in Canned Goods"
        - analyticsTags: Additional analytics tags to pass
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackSearchSubmit(searchTerm: "apple", originalQuery: "app")
     ```
     */
    public func trackSearchSubmit(searchTerm: String, originalQuery: String, group: CIOGroup? = nil, analyticsTags: [String: String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let data = CIOTrackSearchSubmitData(searchTerm: searchTerm, originalQuery: originalQuery, group: group, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags))
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .searchSubmit, completionHandler: completionHandler)
    }

    /**
     Track when a user views a search product listing page

     - Parameters:
        - searchTerm: The term that the user searched for
        - resultCount: The number of search results returned in total
        - customerIDs: **Deprecated**. Use `items` (v4.2.0) instead. The list of item id's returned in the search
        - items: The list of items returned in the search (Preferred over customerIDs)
        - resultID: Identifier of result set
        - analyticsTags: Additional analytics tags to pass
        - completionHandler: The callback to execute on completion.
     
     ### Usage Example: ###
     ```
     // Uses items parameter (preferred)
     constructorIO.trackSearchResultsLoaded(searchTerm: "tooth", resultCount: 789, items: [CIOItem(customerID: "1234567-AB", itemName: "Toothpicks")])

     // Uses customerIDs parameter (deprecated)
     constructorIO.trackSearchResultsLoaded(searchTerm: "tooth", resultCount: 789, customerIDs: ["1234567-AB", "1234765-CD", "1234576-DE"])
     ```
     */
    public func trackSearchResultsLoaded(searchTerm: String, resultCount: Int, customerIDs: [String]? = nil, items: [CIOItem]? = nil, resultID: String? = nil, analyticsTags: [String: String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let data = CIOTrackSearchResultsLoadedData(searchTerm: searchTerm, resultCount: resultCount, resultID: resultID, url: "Not Available", customerIDs: customerIDs, items: items, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags))
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .searchResultsLoaded, completionHandler: completionHandler)
    }

    /**
     Track when a user clicks a result that appears within a search product listing page

     - Parameters:
        - itemName: The item name.
        - customerID: The item ID.
        - variationID: The variation ID
        - searchTerm: The term that the user searched for (defaults to 'TERM_UNKNOWN')
        - sectionName: The name of the autocomplete section the term came from (defaults to "products")
        - resultID: Identifier of result set
        - slCampaignID: The campaign ID
        - slCampaignOwner: The campaign owner
        - completionHandler: The callback to execute on completion.
     
     ### Usage Example: ###
     ```
     constructorIO.trackSearchResultClick(itemName: "Fashionable Toothpicks", customerID: "1234567-AB", variationID: "1234567-AB-47398", searchTerm: "tooth", sectionName: "Products",  resultID: "179b8a0e-3799-4a31-be87-127b06871de2", slCampaignID: "camp123", slCampaignOwner: "own123")
     ```
     */
    public func trackSearchResultClick(itemName: String, customerID: String, variationID: String? = nil, searchTerm: String? = nil, sectionName: String? = nil, resultID: String? = nil, slCampaignID: String? = nil, slCampaignOwner: String? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let term = searchTerm == nil ? "TERM_UNKNOWN" : (searchTerm!.isEmpty) ? "TERM_UNKNOWN" : searchTerm
        let data = CIOTrackSearchResultClickData(searchTerm: term!, itemName: itemName, customerID: customerID, sectionName: section, resultID: resultID, variationID: variationID, slCampaignID: slCampaignID, slCampaignOwner: slCampaignOwner)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .searchResultClick, completionHandler: completionHandler)
    }

    /**
     Track when a user views a browse product listing page

     - Parameters:
        - filterName: The name of the primary filter that the user browsed for (i.e "group_id")
        - filterValue: The value of the primary filter that the user browsed for (i.e "sales")
        - resultCount: The number of results returned in total
        - customerIDs: **Deprecated**. Use `items` (v4.2.0) instead. The list of item id's returned in the browse
        - items: The list of items returned in the browse (Preferred over customerIDs)
        - resultID: Identifier of result set
        - analyticsTags: Additional analytics tags to pass
        - completionHandler: The callback to execute on completion.
     
     ### Usage Example: ###
     ```
     // Uses items parameter (preferred)
     constructorIO.trackBrowseResultsLoaded(filterName: "group_id", filterValue: "sales", resultCount: 674, items: [CIOItem(customerID: "123-AB", itemName: "Toothpicks")])

     // Uses customerIDs parameter (deprecated)
     constructorIO.trackBrowseResultsLoaded(filterName: "group_id", filterValue: "sales", resultCount: 674, customerIDs: ["123-AB", "456-CD"])
     ```
     */
    public func trackBrowseResultsLoaded(filterName: String, filterValue: String, resultCount: Int, customerIDs: [String]? = nil, items: [CIOItem]? = nil, resultID: String? = nil, analyticsTags: [String: String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let data = CIOTrackBrowseResultsLoadedData(filterName: filterName, filterValue: filterValue, resultCount: resultCount, resultID: resultID, url: "Not Available", customerIDs: customerIDs, items: items, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags))
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .browseResultsLoaded, completionHandler: completionHandler)
    }

    /**
     Track when a user clicks a result that appears within a browse product listing page

     - Parameters:
        - customerID: The item ID.
        - variationID: The variation ID
        - filterName: The name of the primary filter that the user browsed for (i.e "group_id")
        - filterValue: The value of the primary filter that the user browsed for (i.e "sales")
        - resultPositionOnPage: The position of clicked item
        - sectionName: The name of the autocomplete section the term came from
        - resultID: Identifier of result set
        - slCampaignID: The campaign ID
        - slCampaignOwner: The campaign owner
        - analyticsTags: Additional analytics tags to pass
        - completionHandler: The callback to execute on completion.
     
     ### Usage Example: ###
     ```
     constructorIO.trackBrowseResultClick(filterName: "group_id", filterValue: "sales", customerID: "7654321-BA", variationID: "7654321-BA-738", resultPositionOnPage: 4, sectionName: "Products", resultID: "179b8a0e-3799-4a31-be87-127b06871de2")
     ```
     */
    public func trackBrowseResultClick(customerID: String, variationID: String? = nil, filterName: String, filterValue: String, resultPositionOnPage: Int?, sectionName: String? = nil, resultID: String? = nil, slCampaignID: String? = nil, slCampaignOwner: String? = nil, analyticsTags: [String: String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackBrowseResultClickData(filterName: filterName, filterValue: filterValue, customerID: customerID, resultPositionOnPage: resultPositionOnPage, sectionName: section, resultID: resultID, variationID: variationID, slCampaignID: slCampaignID, slCampaignOwner: slCampaignOwner, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags))
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .browseResultClick, completionHandler: completionHandler)
    }

    /**
     Track when a user views a pod of recommendation results

     - Parameters:
        - podID: The pod ID
        - numResultsViewed: The count of results that is visible to the user
        - customerIDs: The list of item id's returned in the recommendation pod (**Deprecated**. Use `items` (v4.2.0) instead.)
        - items: The list of items returned in the recommendation pod (Preferred over customerIDs)
        - resultPage: The current page that recommendation result is on
        - resultCount: The total number of recommendation results
        - sectionName: The name of the autocomplete section the term came from
        - resultID: Identifier of result set
        - analyticsTags: Additional analytics tags to pass
        - seedItemIDs: The item ID(s) used as seeds when generating recommendations for this pod
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     // Uses items parameter (preferred)
     constructorIO.trackRecommendationResultsView(podID: "pdp_best_sellers", numResultsViewed: 5, items: [CIOItem(customerID: "1234567-AB", variationID: "1234567-AB-47398"), CIOItem(customerID: "1234567-CD", variationID: "1234567-CD-8910")], resultPage: 1, resultCount: 10, resultID: "179b8a0e-3799-4a31-be87-127b06871de2", seedItemIDs: ["seed-item-123"])
     
     // Uses customerIDs parameter (deprecated)
     constructorIO.trackRecommendationResultsView(podID: "pdp_best_sellers", numResultsViewed: 5, customerIDs: ["1234567-AB", "1234567-AC"], resultPage: 1, resultCount: 10, resultID: "179b8a0e-3799-4a31-be87-127b06871de2", seedItemIDs: ["seed-item-123"])
     ```
     */
    public func trackRecommendationResultsView(podID: String, numResultsViewed: Int? = nil, customerIDs: [String]? = nil, items: [CIOItem]? = nil, resultPage: Int? = nil, resultCount: Int? = nil, sectionName: String? = nil, resultID: String? = nil, analyticsTags: [String: String]? = nil, seedItemIDs: [String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackRecommendationResultsViewData(podID: podID, numResultsViewed: numResultsViewed, customerIDs: customerIDs, resultPage: resultPage, resultCount: resultCount, sectionName: section, resultID: resultID, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags), seedItemIDs: seedItemIDs, items: items)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .recommendationResultsView, completionHandler: completionHandler)
    }

    /**
     Track when a user clicks an item that appears within a list of recommendation results

     - Parameters:
        - podID: The pod ID
        - strategyID: The strategy ID that fulfilled the pod
        - customerID: The item ID
        - variationID: The item variation ID
        - numResultsPerPage: The count of recommendation results on each page
        - resultPage: The current page that recommendation result is on
        - resultCount: The total number of recommendation results
        - resultPositionOnPage: The position of the recommendation result that was clicked on
        - sectionName: The name of the autocomplete section the term came from
        - resultID: Identifier of result set
        - analyticsTags: Additional analytics tags to pass
        - seedItemIDs: The item ID(s) used as seeds when generating recommendations for this pod
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackRecommendationResultClick(podID: "pdp_best_sellers", strategyID: "best_sellers", customerID: "P183021", variationID: "7281930", numResultsPerPage: 30, resultPage: 1, resultCount: 15, resultPositionOnPage: 1, resultID: "179b8a0e-3799-4a31-be87-127b06871de2", seedItemIDs: ["seed-item-123"])
     ```
     */
    public func trackRecommendationResultClick(podID: String, strategyID: String? = nil, customerID: String, variationID: String? = nil, numResultsPerPage: Int? = nil, resultPage: Int? = nil, resultCount: Int? = nil, resultPositionOnPage: Int? = nil, sectionName: String? = nil, resultID: String? = nil, analyticsTags: [String: String]? = nil, seedItemIDs: [String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackRecommendationResultClickData(podID: podID, strategyID: strategyID, customerID: customerID, variationID: variationID, numResultsPerPage: numResultsPerPage, resultPage: resultPage, resultCount: resultCount, resultPositionOnPage: resultPositionOnPage, sectionName: section, resultID: resultID, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags), seedItemIDs: seedItemIDs)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .recommendationResultClick, completionHandler: completionHandler)
    }

    /**
     Track when a user performs an action indicating interest in an item (add to cart, add to wishlist, etc.)

     - Parameters:
        - itemName: The item name.
        - customerID: The item ID.
        - variationID: The variation ID
        - revenue: The revenue of the item.
        - searchTerm: The term that the user searched for if searching (defaults to 'TERM_UNKNOWN')
        - sectionName: The name of the autocomplete section the term came from (defaults to "products")
        - conversionType: The type of conversion (defaults to "add_to_cart")
        - displayName: Display name for the custom conversion type
        - isCustomType: Specify if type is a custom conversion type
        - analyticsTags: Additional analytics tags to pass
        - completionHandler: The callback to execute on completion.
     
     ### Usage Example: ###
     ```
     constructorIO.trackConversion(itemName: "Fashionable Toothpicks", customerID: "1234567-AB", variationID: "1234567-AB-47398", revenue: 12.99, searchTerm: "tooth")
     ```
     */
    public func trackConversion(itemName: String, customerID: String, variationID: String? = nil, revenue: Double?, searchTerm: String? = nil, sectionName: String? = nil, conversionType: String? = nil, displayName: String? = nil, isCustomType: Bool? = nil, analyticsTags: [String: String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let type = conversionType ?? Constants.Track.defaultConversionType
        let term = searchTerm == nil ? "TERM_UNKNOWN" : (searchTerm!.isEmpty) ? "TERM_UNKNOWN" : searchTerm
        let data = CIOTrackConversionData(searchTerm: term!, itemName: itemName, customerID: customerID, sectionName: section, revenue: revenue, conversionType: type, variationID: variationID, displayName: displayName, isCustomType: isCustomType, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags))
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .conversion, completionHandler: completionHandler)
    }

    /**
     Track when a user completes an order (usually fired on order confirmation page)

     - Parameters:
        - customerIDs: The item IDs purchased
        - revenue: The revenue of the purchase
        - orderID: The order identifier
        - sectionName: The name of the autocomplete section the term came from (defaults to "products")
        - analyticsTags: Additional analytics tags to pass
        - completionHandler: The callback to execute on completion.
     
     ### Usage Example: ###
     ```
     constructorIO.trackPurchase(customerIDs: ["123-AB", "456-CD"], revenue: 34.49, orderID: "343-315")
     ```
     */
    public func trackPurchase(customerIDs: [String], sectionName: String? = nil, revenue: Double? = nil, orderID: String? = nil, analyticsTags: [String: String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackPurchaseData(customerIDs: customerIDs, sectionName: section, revenue: revenue, orderID: orderID, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags))
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .purchase, completionHandler: completionHandler)
    }

    /**
     Track when a user completes an order (usually fired on order confirmation page)

     - Parameters:
        - items: The items purchased
        - revenue: The revenue of the purchase
        - orderID: The order identifier
        - sectionName: The name of the autocomplete section the term came from (defaults to "products")
        - analyticsTags: Additional analytics tags to pass
        - completionHandler: The callback to execute on completion.
     
     ### Usage Example: ###
     ```
     constructorIO.trackPurchase(items: [CIOItem(customerID: "123-AB"), CIOItem(customerID: "456-CD")], revenue: 34.49, orderID: "343-315")
     ```
     */
    public func trackPurchase(items: [CIOItem], sectionName: String? = nil, revenue: Double? = nil, orderID: String? = nil, analyticsTags: [String: String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackPurchaseData(items: items, sectionName: section, revenue: revenue, orderID: orderID, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags))
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .purchase, completionHandler: completionHandler)
    }

    /**
     Track when a user views a product detail page

     - Parameters:
        - customerID: The item ID
        - itemName: The item name
        - variationID: The id of the variation
        - sectionName: The name of the section the product is in.
        - analyticsTags: Additional analytics tags to pass
        - url: The url of the product
     
     ### Usage Example: ###
     ```
     constructorIO.trackItemDetailLoad(customerID: "7654321-BA", itemName: "Pencil", variationID: "7654321-BA-738", sectionName: "Products", url: "test.com/764321")
     ```
     */
    public func trackItemDetailLoad(customerID: String, itemName: String, variationID: String? = nil, sectionName: String? = nil, url: String? = nil, analyticsTags: [String: String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackItemDetailLoadData(itemName: itemName, customerID: customerID, variationID: variationID, sectionName: section, url: url ?? "Not Available", analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags))
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .itemDetailLoad, completionHandler: completionHandler)
    }

    private func trackSessionStart(session: Int, completionHandler: TrackingCompletionHandler? = nil) {
        let request = self.buildSessionStartRequest(session: session)
        executeTracking(request, event: .sessionStart, completionHandler: completionHandler)
    }

    /**
     Track when a user views a quizzes results page

     - Parameters:
        - quizID: The quiz identifier
        - quizVersionID: The quiz version identifier
        - quizSessionID: The quiz session identifier associated with this conversion event
        - resultID: The identifier of result set returned by the Constructor quiz response
        - resultPage: The current page of the results
        - resultCount: The total number of results
        - sectionName: The name of the autocomplete section the results came from
        - analyticsTags: Additional analytics tags to pass
        - completionHandler: The callback to execute on completion.
     
     ### Usage Example: ###
     ```
     constructorIO.trackQuizResultsLoaded(quizID: "coffee-quiz", quizVersionID: "1231244", quizSessionID: "123", resultCount: 20)
     ```
     */
    public func trackQuizResultsLoaded(quizID: String, quizVersionID: String, quizSessionID: String, resultID: String? = nil, resultPage: Int? = nil, resultCount: Int? = nil, sectionName: String? = nil, analyticsTags: [String: String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackQuizResultsLoadedData(quizID: quizID, quizVersionID: quizVersionID, quizSessionID: quizSessionID, resultID: resultID, resultPage: resultPage, resultCount: resultCount, sectionName: section, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags))
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .quizResultsLoaded, completionHandler: completionHandler)
    }

    /**
     Track when a user clicks a result that appears within a quizzes results page

     - Parameters:
        - quizID: The quiz identifier
        - quizVersionID: The quiz version identifier
        - quizSessionID: The quiz session identifier associated with this conversion event
        - customerID: The item ID.
        - variationID: The variation ID
        - itemName: The product item name
        - resultID: The identifier of result set returned by the Constructor quiz response
        - resultPage: The current page of the results
        - resultCount: The total number of results
        - numResultsPerPage: The number of results on the current page
        - resultPositionOnPage: The position of clicked item
        - sectionName: The name of the autocomplete section the result came from
        - analyticsTags: Additional analytics tags to pass
        - completionHandler: The callback to execute on completion.
     
     ### Usage Example: ###
     ```
     constructorIO.trackQuizResultClick(quizID: "coffee-quiz", quizVersionID: "1231244", quizSessionID: "123", customerID: "123", itemName: "espresso")
     ```
     */
    public func trackQuizResultClick(quizID: String, quizVersionID: String, quizSessionID: String, customerID: String, variationID: String? = nil, itemName: String? = nil, resultID: String? = nil, resultPage: Int? = nil, resultCount: Int? = nil, numResultsPerPage: Int? = nil, resultPositionOnPage: Int? = nil, sectionName: String? = nil, analyticsTags: [String: String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackQuizResultClickData(quizID: quizID, quizVersionID: quizVersionID, quizSessionID: quizSessionID, customerID: customerID, variationID: variationID, itemName: itemName, resultID: resultID, resultPage: resultPage, resultCount: resultCount, numResultsPerPage: numResultsPerPage, resultPositionOnPage: resultPositionOnPage, sectionName: section, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags))
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .quizResultClick, completionHandler: completionHandler)
    }

    /**
     Track when a user clicks a result that appears within a quizzes results page

     - Parameters:
        - quizID: The quiz identifier
        - quizVersionID: The quiz version identifier
        - quizSessionID: The quiz session identifier associated with this conversion event
        - customerID: The item ID.
        - variationID: The variation ID
        - itemName: The product item name
        - revenue: The sale price if available, otherwise the regular (retail) price of item
        - conversionType: The type of conversion (defaults to "add_to_cart")
        - isCustomType: The flag to specify if type is custom conversion type
        - displayName: The display name for the custom conversion type
        - sectionName: The name of the autocomplete section the result came from
        - analyticsTags: Additional analytics tags to pass
        - completionHandler: The callback to execute on completion.
 
     ### Usage Example: ###
     ```
     constructorIO.trackQuizConversion(quizID: "coffee-quiz", quizVersionID: "1231244", quizSessionID: "3123", customerID: "123", variationID: "167", itemName: "espresso", revenue: 20.0)
     ```
     */
    public func trackQuizConversion(quizID: String, quizVersionID: String, quizSessionID: String, customerID: String, variationID: String? = nil, itemName: String? = nil, revenue: Double? = nil, conversionType: String? = nil, isCustomType: Bool? = nil, displayName: String? = nil, sectionName: String? = nil, analyticsTags: [String: String]? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackQuizConversionData(quizID: quizID, quizVersionID: quizVersionID, quizSessionID: quizSessionID, customerID: customerID, variationID: variationID, itemName: itemName, revenue: revenue, conversionType: conversionType, isCustomType: isCustomType, displayName: displayName, sectionName: section, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: analyticsTags))
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .quizConversion, completionHandler: completionHandler)
    }

    /**
     Track when a user clicks on a generic result

     - Parameters:
        - itemID: The ID of the item that was clicked
        - itemName: The name of the item that was clicked
        - variationID: Optional; Variation ID of the item
        - sectionName: Optional; The name of the section the product is in

     ### Usage Example: ###
     ```
    
     constructorIO.trackGenericResultClick(itemID: "7654321-BA", itemName: "Pencil", variationID: "7654321-BA-738", sectionName: "Products")
     ```
     */
    public func trackGenericResultClick(itemID: String, itemName: String, variationID: String? = nil, sectionName: String? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackGenericResultClick(itemID: itemID, itemName: itemName, variationID: variationID, sectionName: section)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .genericResultClick, completionHandler: completionHandler)
    }

    /**
     Track when a user submits a query to the agent (Agent Search Assistant)

     - Parameters:
        - intent: The intent the user submitted
        - sectionName: The name of the section the results are associated with
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackAgentSubmit(intent: "show me healthy snacks")
     ```
     */
    public func trackAgentSubmit(intent: String, sectionName: String? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackAgentSubmitData(intent: intent, sectionName: section)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .agentSubmit, completionHandler: completionHandler)
    }

    /**
     Track when the agent begins loading results for a submitted intent (Agent Search Assistant)

     - Parameters:
        - intent: The intent the user submitted
        - sectionName: The name of the section the results are associated with
        - intentResultID: Identifier of the intent result set
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackAgentResultLoadStarted(intent: "show me healthy snacks", intentResultID: "179b8a0e-3799-4a31-be87-127b06871de2")
     ```
     */
    public func trackAgentResultLoadStarted(intent: String, sectionName: String? = nil, intentResultID: String? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackAgentResultLoadStartedData(intent: intent, sectionName: section, intentResultID: intentResultID)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .agentResultLoadStarted, completionHandler: completionHandler)
    }

    /**
     Track when the agent finishes loading results for a submitted intent (Agent Search Assistant)

     - Parameters:
        - intent: The intent the user submitted
        - searchResultCount: The total number of results that were loaded
        - sectionName: The name of the section the results are associated with
        - intentResultID: Identifier of the intent result set
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackAgentResultLoadFinished(intent: "show me healthy snacks", searchResultCount: 25, intentResultID: "179b8a0e-3799-4a31-be87-127b06871de2")
     ```
     */
    public func trackAgentResultLoadFinished(intent: String, searchResultCount: Int, sectionName: String? = nil, intentResultID: String? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackAgentResultLoadFinishedData(intent: intent, searchResultCount: searchResultCount, sectionName: section, intentResultID: intentResultID)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .agentResultLoadFinished, completionHandler: completionHandler)
    }

    /**
     Track when a user clicks a result returned by the agent (Agent Search Assistant)

     - Parameters:
        - intent: The intent the user submitted
        - searchResultID: Identifier of the search result set
        - itemID: The item ID
        - itemName: The item name
        - variationID: The variation ID
        - sectionName: The name of the section the results are associated with
        - intentResultID: Identifier of the intent result set
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackAgentResultClick(intent: "show me healthy snacks", searchResultID: "179b8a0e-3799-4a31-be87-127b06871de2", itemID: "7654321-BA", itemName: "Trail Mix", variationID: "7654321-BA-738")
     ```
     */
    public func trackAgentResultClick(intent: String, searchResultID: String, itemID: String? = nil, itemName: String? = nil, variationID: String? = nil, sectionName: String? = nil, intentResultID: String? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackAgentResultClickData(intent: intent, searchResultID: searchResultID, itemID: itemID, itemName: itemName, variationID: variationID, sectionName: section, intentResultID: intentResultID)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .agentResultClick, completionHandler: completionHandler)
    }

    /**
     Track when a user views results returned by the agent (Agent Search Assistant)

     - Parameters:
        - intent: The intent the user submitted
        - searchResultID: Identifier of the search result set
        - numResultsViewed: The count of results that is visible to the user
        - items: The items that were viewed (capped at 100)
        - sectionName: The name of the section the results are associated with
        - intentResultID: Identifier of the intent result set
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackAgentResultView(intent: "show me healthy snacks", searchResultID: "179b8a0e-3799-4a31-be87-127b06871de2", numResultsViewed: 5, items: [CIOItem(customerID: "7654321-BA")])
     ```
     */
    public func trackAgentResultView(intent: String, searchResultID: String, numResultsViewed: Int, items: [CIOItem]? = nil, sectionName: String? = nil, intentResultID: String? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackAgentResultViewData(intent: intent, searchResultID: searchResultID, numResultsViewed: numResultsViewed, items: items, sectionName: section, intentResultID: intentResultID)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .agentResultView, completionHandler: completionHandler)
    }

    /**
     Track when a user submits a search from within an agent result (Agent Search Assistant)

     - Parameters:
        - intent: The intent the user submitted
        - searchTerm: The search term that was submitted
        - searchResultID: Identifier of the search result set
        - sectionName: The name of the section the results are associated with
        - intentResultID: Identifier of the intent result set
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackAgentSearchSubmit(intent: "show me healthy snacks", searchTerm: "trail mix", searchResultID: "179b8a0e-3799-4a31-be87-127b06871de2")
     ```
     */
    public func trackAgentSearchSubmit(intent: String, searchTerm: String, searchResultID: String, sectionName: String? = nil, intentResultID: String? = nil, completionHandler: TrackingCompletionHandler? = nil) {
        let section = sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackAgentSearchSubmitData(intent: intent, searchTerm: searchTerm, searchResultID: searchResultID, sectionName: section, intentResultID: intentResultID)
        let request = self.buildRequest(data: data)
        executeTracking(request, event: .agentSearchSubmit, completionHandler: completionHandler)
    }

    /**
     Track when a user focuses on the Product Insights Agent input element

     - Parameters:
        - request: The focus request. See `CIOTrackProductInsightsAgentFocusRequest` for the available fields
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackProductInsightsAgentFocus(CIOTrackProductInsightsAgentFocusRequest(itemID: "10001", itemName: "Item1", variationID: "10001-A"))
     ```
     */
    public func trackProductInsightsAgentFocus(_ request: CIOTrackProductInsightsAgentFocusRequest, completionHandler: TrackingCompletionHandler? = nil) {
        let section = request.sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackProductInsightsAgentFocusData(itemID: request.itemID, itemName: request.itemName, variationID: request.variationID, threadID: request.threadID, sectionName: section, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: request.analyticsTags))
        let urlRequest = self.buildRequest(data: data)
        executeTracking(urlRequest, event: .productInsightsAgentFocus, completionHandler: completionHandler)
    }

    /**
     Track when the Product Insights Agent element disappears from the visible part of the page

     - Parameters:
        - request: The out of view request. See `CIOTrackProductInsightsAgentOutOfViewRequest` for the available fields
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackProductInsightsAgentOutOfView(CIOTrackProductInsightsAgentOutOfViewRequest(itemID: "10001", itemName: "Item1", variationID: "10001-A"))
     ```
     */
    public func trackProductInsightsAgentOutOfView(_ request: CIOTrackProductInsightsAgentOutOfViewRequest, completionHandler: TrackingCompletionHandler? = nil) {
        let section = request.sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackProductInsightsAgentOutOfViewData(itemID: request.itemID, itemName: request.itemName, variationID: request.variationID, threadID: request.threadID, sectionName: section, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: request.analyticsTags))
        let urlRequest = self.buildRequest(data: data)
        executeTracking(urlRequest, event: .productInsightsAgentOutOfView, completionHandler: completionHandler)
    }

    /**
     Track when the Product Insights Agent element appears in the visible part of the page

     - Parameters:
        - request: The view request. See `CIOTrackProductInsightsAgentViewRequest` for the available fields
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackProductInsightsAgentView(CIOTrackProductInsightsAgentViewRequest(itemID: "10001", questions: [CIOProductInsightsAgentQuestion(question: "Why choose this?", questionTopic: "highlights"), CIOProductInsightsAgentQuestion(question: "How is this product made?")], itemName: "Item1", variationID: "10001-A"))
     ```
     */
    public func trackProductInsightsAgentView(_ request: CIOTrackProductInsightsAgentViewRequest, completionHandler: TrackingCompletionHandler? = nil) {
        let section = request.sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackProductInsightsAgentViewData(itemID: request.itemID, questions: request.questions, itemName: request.itemName, variationID: request.variationID, threadID: request.threadID, sectionName: section, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: request.analyticsTags))
        let urlRequest = self.buildRequest(data: data)
        executeTracking(urlRequest, event: .productInsightsAgentView, completionHandler: completionHandler)
    }

    /**
     Track the periods of time during which the Product Insights Agent element was visible on the page

     - Parameters:
        - request: The views request. See `CIOTrackProductInsightsAgentViewsRequest` for the available fields
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackProductInsightsAgentViews(CIOTrackProductInsightsAgentViewsRequest(itemID: "10001", questions: [CIOProductInsightsAgentQuestion(question: "Why choose this?", questionTopic: "highlights"), CIOProductInsightsAgentQuestion(question: "How is this product made?")], viewTimespans: [CIOProductInsightsAgentViewTimespan(start: Date(timeIntervalSince1970: 1792636805.125), end: Date(timeIntervalSince1970: 1792636810.5))], itemName: "Item1", variationID: "10001-A"))
     ```
     */
    public func trackProductInsightsAgentViews(_ request: CIOTrackProductInsightsAgentViewsRequest, completionHandler: TrackingCompletionHandler? = nil) {
        let section = request.sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackProductInsightsAgentViewsData(itemID: request.itemID, questions: request.questions, viewTimespans: request.viewTimespans, itemName: request.itemName, variationID: request.variationID, threadID: request.threadID, sectionName: section, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: request.analyticsTags))
        let urlRequest = self.buildRequest(data: data)
        executeTracking(urlRequest, event: .productInsightsAgentViews, completionHandler: completionHandler)
    }

    /**
     Track when a user clicks on a question within the Product Insights Agent

     - Parameters:
        - request: The question click request. See `CIOTrackProductInsightsAgentQuestionClickRequest` for the available fields
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackProductInsightsAgentQuestionClick(CIOTrackProductInsightsAgentQuestionClickRequest(itemID: "10001", question: "Why choose this?", itemName: "Item1", variationID: "10001-A"))
     ```
     */
    public func trackProductInsightsAgentQuestionClick(_ request: CIOTrackProductInsightsAgentQuestionClickRequest, completionHandler: TrackingCompletionHandler? = nil) {
        let section = request.sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackProductInsightsAgentQuestionClickData(itemID: request.itemID, question: request.question, questionTopic: request.questionTopic, itemName: request.itemName, variationID: request.variationID, threadID: request.threadID, sectionName: section, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: request.analyticsTags))
        let urlRequest = self.buildRequest(data: data)
        executeTracking(urlRequest, event: .productInsightsAgentQuestionClick, completionHandler: completionHandler)
    }

    /**
     Track when a user submits a question to the Product Insights Agent

     - Parameters:
        - request: The question submit request. See `CIOTrackProductInsightsAgentQuestionSubmitRequest` for the available fields
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackProductInsightsAgentQuestionSubmit(CIOTrackProductInsightsAgentQuestionSubmitRequest(itemID: "10001", question: "Why choose this?", itemName: "Item1", variationID: "10001-A"))
     ```
     */
    public func trackProductInsightsAgentQuestionSubmit(_ request: CIOTrackProductInsightsAgentQuestionSubmitRequest, completionHandler: TrackingCompletionHandler? = nil) {
        let section = request.sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackProductInsightsAgentQuestionSubmitData(itemID: request.itemID, question: request.question, questionTopic: request.questionTopic, itemName: request.itemName, variationID: request.variationID, threadID: request.threadID, sectionName: section, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: request.analyticsTags))
        let urlRequest = self.buildRequest(data: data)
        executeTracking(urlRequest, event: .productInsightsAgentQuestionSubmit, completionHandler: completionHandler)
    }

    /**
     Track when a user gives feedback on the usefulness of a Product Insights Agent answer

     - Parameters:
        - request: The answer feedback request. See `CIOTrackProductInsightsAgentAnswerFeedbackRequest` for the available fields
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackProductInsightsAgentAnswerFeedback(CIOTrackProductInsightsAgentAnswerFeedbackRequest(itemID: "10001", feedbackLabel: .thumbsUp, qnaResultID: "qna-result-123", itemName: "Item1", variationID: "10001-A"))
     ```
     */
    public func trackProductInsightsAgentAnswerFeedback(_ request: CIOTrackProductInsightsAgentAnswerFeedbackRequest, completionHandler: TrackingCompletionHandler? = nil) {
        let section = request.sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackProductInsightsAgentAnswerFeedbackData(itemID: request.itemID, feedbackLabel: request.feedbackLabel, qnaResultID: request.qnaResultID, itemName: request.itemName, variationID: request.variationID, threadID: request.threadID, sectionName: section, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: request.analyticsTags))
        let urlRequest = self.buildRequest(data: data)
        executeTracking(urlRequest, event: .productInsightsAgentAnswerFeedback, completionHandler: completionHandler)
    }

    /**
     Track when a user clicks on a recommended product within the Product Insights Agent

     - Parameters:
        - request: The result click request. See `CIOTrackProductInsightsAgentResultClickRequest` for the available fields
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackProductInsightsAgentResultClick(CIOTrackProductInsightsAgentResultClickRequest(itemID: "10002", question: "Why choose this?", seedItemID: "10001", position: 3, seedItemName: "Item1", seedVariationID: "10001-A", qnaResultID: "qna-result-123", itemName: "Item2", variationID: "10002-A"))
     ```
     */
    public func trackProductInsightsAgentResultClick(_ request: CIOTrackProductInsightsAgentResultClickRequest, completionHandler: TrackingCompletionHandler? = nil) {
        let section = request.sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackProductInsightsAgentResultClickData(itemID: request.itemID, question: request.question, seedItemID: request.seedItemID, position: request.position, seedItemName: request.seedItemName, seedVariationID: request.seedVariationID, qnaResultID: request.qnaResultID, itemName: request.itemName, variationID: request.variationID, threadID: request.threadID, sectionName: section, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: request.analyticsTags))
        let urlRequest = self.buildRequest(data: data)
        executeTracking(urlRequest, event: .productInsightsAgentResultClick, completionHandler: completionHandler)
    }

    /**
     Track when a user views an answer provided by the Product Insights Agent

     - Parameters:
        - request: The answer view request. See `CIOTrackProductInsightsAgentAnswerViewRequest` for the available fields
        - completionHandler: The callback to execute on completion.

     ### Usage Example: ###
     ```
     constructorIO.trackProductInsightsAgentAnswerView(CIOTrackProductInsightsAgentAnswerViewRequest(itemID: "10001", question: "Why choose this?", answerText: "This product is made from recycled materials.", qnaResultID: "qna-result-123", itemName: "Item1", variationID: "10001-A"))
     ```
     */
    public func trackProductInsightsAgentAnswerView(_ request: CIOTrackProductInsightsAgentAnswerViewRequest, completionHandler: TrackingCompletionHandler? = nil) {
        let section = request.sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName
        let data = CIOTrackProductInsightsAgentAnswerViewData(itemID: request.itemID, question: request.question, answerText: request.answerText, questionTopic: request.questionTopic, qnaResultID: request.qnaResultID, items: request.items, followUpQuestions: request.followUpQuestions, itemName: request.itemName, variationID: request.variationID, threadID: request.threadID, sectionName: section, analyticsTags: mergeAnalyticsTags(defaultAnalyticsTags: self.config.defaultAnalyticsTags, newAnalyticsTags: request.analyticsTags))
        let urlRequest = self.buildRequest(data: data)
        executeTracking(urlRequest, event: .productInsightsAgentAnswerView, completionHandler: completionHandler)
    }

    /**
     Set a custom clientID

     - Parameters:
        - clientID: The Client ID

     ### Usage Example: ###
     ```
     constructorIO.setClientId(clientID: "new-client-id")
     ```
     */
    public func setClientId(clientID: String) {
        self.clientID = clientID
        clientIdLoader.saveClientId(clientID)
    }

    /**
     Set a custom sessionID

     - Parameters:
        - sessionID: The Session ID

     ### Usage Example: ###
     ```
     constructorIO.setSessionId(sessionID: 1234)
     ```
     */
    public func setSessionId(sessionID: Int) {
        self.sessionID = sessionID
    }

    /**
     Add a listener for the tracking events of this client

     While `debugMode` is enabled in the config, the listener is called with every tracking event that is sent: on the main queue, once the request of the event has completed, and before the completion handler of the tracking call.

     The listener is not retained, so keep a reference to it for as long as it should receive events. It does not have to be removed before it is deallocated. Adding a listener that was already added does nothing. Add and remove listeners on the main queue.

     - Parameters:
        - listener: The listener to add

     ### Usage Example: ###
     ```
     class TrackingLog: CIODebugEventListener {
        func didTrack(event: CIODebugEvent) {
            print("\(event.name.rawValue): \(event.errorMessage ?? "sent")")
        }
     }

     let config = ConstructorIOConfig(apiKey: "YOUR API KEY", debugMode: true)
     let constructorIO = ConstructorIO(config: config)

     // Keep the listener in a property as well, as the client does not retain it
     let trackingLog = TrackingLog()
     self.trackingLog = trackingLog
     constructorIO.addDebugEventListener(trackingLog)
     ```
     */
    public func addDebugEventListener(_ listener: CIODebugEventListener) {
        self.debugRecorder.addListener(listener)
    }

    /**
     Remove a listener that was added with `addDebugEventListener(_:)`

     A listener that is removed on the main queue is not called anymore, not even for the events whose requests have already completed.

     - Parameters:
        - listener: The listener to remove

     ### Usage Example: ###
     ```
     constructorIO.removeDebugEventListener(trackingLog)
     ```
     */
    public func removeDebugEventListener(_ listener: CIODebugEventListener) {
        self.debugRecorder.removeListener(listener)
    }
    

    /**
     Merge default and per-request analytics tags, with values in `newAnalyticsTags` taking precedence over matching keys in `defaultAnalyticsTags`

     - Parameters:
        - defaultAnalyticsTags: The analytics tags to merge into
        - newAnalyticsTags: The analytics tags whose values override the default analytics tags' values

     - Returns: The merged analytics tags, or `nil` when both are nil or empty.
     */
    private func mergeAnalyticsTags(defaultAnalyticsTags: [String: String]?, newAnalyticsTags: [String: String]?) -> [String: String]? {
        guard let newAnalyticsTags = newAnalyticsTags, !newAnalyticsTags.isEmpty else {
            return defaultAnalyticsTags?.isEmpty == true ? nil : defaultAnalyticsTags
        }
        guard let defaultAnalyticsTags = defaultAnalyticsTags, !defaultAnalyticsTags.isEmpty else {
            return newAnalyticsTags
        }
        return defaultAnalyticsTags.merging(newAnalyticsTags) { (_, new) in new }
    }


    private func buildRequest(data: CIORequestData) -> URLRequest {
        let requestBuilder = RequestBuilder(apiKey: self.config.apiKey, baseURL: self.config.baseURL ?? Constants.Query.baseURLString)
        self.attachClientID(requestBuilder: requestBuilder)
        self.attachUserID(requestBuilder: requestBuilder)
        self.attachSessionIDWithIncrement(requestBuilder: requestBuilder)
        self.attachABTestCells(requestBuilder: requestBuilder)
        self.attachSegments(requestBuilder: requestBuilder)
        requestBuilder.build(trackData: data)
        return requestBuilder.getRequest()
    }

    private func buildMediaRequest(data: CIORequestData) -> URLRequest {
        let requestBuilder = RequestBuilder(apiKey: self.config.apiKey, baseMediaURL: self.config.baseMediaURL ?? Constants.Query.baseMediaURLString)
        self.attachClientID(requestBuilder: requestBuilder)
        self.attachUserID(requestBuilder: requestBuilder)
        self.attachSessionIDWithIncrement(requestBuilder: requestBuilder)
        self.attachABTestCells(requestBuilder: requestBuilder)
        self.attachSegments(requestBuilder: requestBuilder)
        requestBuilder.build(trackData: data)
        return requestBuilder.getMediaRequest()
    }

    private func buildQuizRequest(data: CIORequestData, finalize: Bool) -> URLRequest {
        let requestBuilder = RequestBuilder(apiKey: self.config.apiKey, baseQuizURL: self.config.baseQuizURL ?? Constants.Query.baseQuizURLString)
        self.attachClientID(requestBuilder: requestBuilder)
        self.attachUserID(requestBuilder: requestBuilder)
        self.attachSessionIDWithIncrement(requestBuilder: requestBuilder)
        self.attachABTestCells(requestBuilder: requestBuilder)
        self.attachSegments(requestBuilder: requestBuilder)
        requestBuilder.build(trackData: data)
        return requestBuilder.getQuizRequest(finalize: finalize)
    }

    private func buildSessionStartRequest(session: Int) -> URLRequest {
        let data = CIOTrackSessionStartData(session: session)
        let requestBuilder = RequestBuilder(apiKey: self.config.apiKey, baseURL: self.config.baseURL ?? Constants.Query.baseURLString)
        self.attachClientID(requestBuilder: requestBuilder)
        self.attachUserID(requestBuilder: requestBuilder)
        self.attachSessionIDWithoutIncrement(requestBuilder: requestBuilder)
        self.attachABTestCells(requestBuilder: requestBuilder)
        self.attachSegments(requestBuilder: requestBuilder)
        requestBuilder.build(trackData: data)
        return requestBuilder.getRequest()
    }

    private func attachClientSessionAndClientID(requestBuilder: RequestBuilder) {
        self.attachClientID(requestBuilder: requestBuilder)
        self.attachSessionIDWithIncrement(requestBuilder: requestBuilder)
    }

    private func attachABTestCells(requestBuilder: RequestBuilder) {
        self.config.testCells?.forEach({ [unowned requestBuilder] cell in
            if !cell.key.isEmpty {
                requestBuilder.set(testCellKey: cell.key, testCellValue: cell.value)
            }
        })
    }

    private func attachSegments(requestBuilder: RequestBuilder) {
        requestBuilder.set(segments: Array(Set((self.config.segments ?? []) + Constants.Query.defaultSegments)))
    }

    private func attachUserID(requestBuilder: RequestBuilder) {
        if let uid = self.userID {
            requestBuilder.set(userID: uid)
        }
    }

    private func attachClientID(requestBuilder: RequestBuilder) {
        if let cID = self.clientID {
            requestBuilder.set(clientID: cID)
        }
    }

    private func attachSessionIDWithIncrement(requestBuilder: RequestBuilder) {
        requestBuilder.set(session: self.sessionManager.getSessionWithIncrement())
    }

    private func attachSessionIDWithoutIncrement(requestBuilder: RequestBuilder) {
        requestBuilder.set(session: self.sessionManager.getSessionWithoutIncrement())
    }

    private func executeAutocomplete(_ request: URLRequest, completionHandler: @escaping AutocompleteQueryCompletionHandler) {
        let dispatchHandlerOnMainQueue = { response in
            DispatchQueue.main.async {
                completionHandler(response)
            }
        }

        self.networkClient.execute(request) { response in
            if let error = response.error {
                dispatchHandlerOnMainQueue(AutocompleteTaskResponse(error: error))
                return
            }

            let data = response.data!
            do {
                let parsedResponse = try self.parseAutocomplete(data)
                dispatchHandlerOnMainQueue(AutocompleteTaskResponse(data: parsedResponse))
            } catch {
                dispatchHandlerOnMainQueue(AutocompleteTaskResponse(error: error))
            }
        }
    }

    private func executeSearch(_ request: URLRequest, completionHandler: @escaping SearchQueryCompletionHandler) {
        let dispatchHandlerOnMainQueue = { response in
            DispatchQueue.main.async {
                completionHandler(response)
            }
        }

        self.networkClient.execute(request) { response in
            if let error = response.error {
                dispatchHandlerOnMainQueue(SearchTaskResponse(error: error))
                return
            }

            let data = response.data!
            do {
                let parsedResponse = try self.parseSearch(data)
                dispatchHandlerOnMainQueue(SearchTaskResponse(data: parsedResponse))
            } catch {
                dispatchHandlerOnMainQueue(SearchTaskResponse(error: error))
            }
        }
    }

    private func executeBrowse(_ request: URLRequest, completionHandler: @escaping BrowseQueryCompletionHandler) {
        let dispatchHandlerOnMainQueue = { response in
            DispatchQueue.main.async {
                completionHandler(response)
            }
        }

        self.networkClient.execute(request) { response in
            if let error = response.error {
                dispatchHandlerOnMainQueue(BrowseTaskResponse(error: error))
                return
            }

            let data = response.data!
            do {
                let parsedResponse = try self.parseBrowse(data)
                dispatchHandlerOnMainQueue(BrowseTaskResponse(data: parsedResponse))
            } catch {
                dispatchHandlerOnMainQueue(BrowseTaskResponse(error: error))
            }
        }
    }

    private func executeBrowseFacets(_ request: URLRequest, completionHandler: @escaping BrowseFacetsQueryCompletionHandler) {
        let dispatchHandlerOnMainQueue = { response in
            DispatchQueue.main.async {
                completionHandler(response)
            }
        }

        self.networkClient.execute(request) { response in
            if let error = response.error {
                dispatchHandlerOnMainQueue(BrowseFacetsTaskResponse(error: error))
                return
            }

            let data = response.data!
            do {
                let parsedResponse = try self.parseBrowseFacets(data)
                dispatchHandlerOnMainQueue(BrowseFacetsTaskResponse(data: parsedResponse))
            } catch {
                dispatchHandlerOnMainQueue(BrowseFacetsTaskResponse(error: error))
            }
        }
    }

    private func executeBrowseFacetOptions(_ request: URLRequest, completionHandler: @escaping BrowseFacetOptionsQueryCompletionHandler) {
        let dispatchHandlerOnMainQueue = { response in
            DispatchQueue.main.async {
                completionHandler(response)
            }
        }

        self.networkClient.execute(request) { response in
            if let error = response.error {
                dispatchHandlerOnMainQueue(BrowseFacetOptionsTaskResponse(error: error))
                return
            }

            let data = response.data!
            do {
                let parsedResponse = try self.parseBrowseFacetOptions(data)
                dispatchHandlerOnMainQueue(BrowseFacetOptionsTaskResponse(data: parsedResponse))
            } catch {
                dispatchHandlerOnMainQueue(BrowseFacetOptionsTaskResponse(error: error))
            }
        }
    }

    private func executeRecommendations(_ request: URLRequest, completionHandler: @escaping RecommendationsQueryCompletionHandler) {
        let dispatchHandlerOnMainQueue = { response in
            DispatchQueue.main.async {
                completionHandler(response)
            }
        }

        self.networkClient.execute(request) { response in
            if let error = response.error {
                dispatchHandlerOnMainQueue(RecommendationsTaskResponse(error: error))
                return
            }

            let data = response.data!
            do {
                let parsedResponse = try self.parseRecommendations(data)
                dispatchHandlerOnMainQueue(RecommendationsTaskResponse(data: parsedResponse))
            } catch {
                dispatchHandlerOnMainQueue(RecommendationsTaskResponse(error: error))
            }
        }
    }

    private func executeGetQuizNextQuestion(_ request: URLRequest, completionHandler: @escaping QuizQuestionQueryCompletionHandler) {
        let dispatchHandlerOnMainQueue = { response in
            DispatchQueue.main.async {
                completionHandler(response)
            }
        }

        self.networkClient.execute(request) { response in
            if let error = response.error {
                dispatchHandlerOnMainQueue(QuizQuestionTaskResponse(error: error))
                return
            }

            let data = response.data!
            do {
                let parsedResponse = try self.parseQuizQuestion(data)
                dispatchHandlerOnMainQueue(QuizQuestionTaskResponse(data: parsedResponse))
            } catch {
                dispatchHandlerOnMainQueue(QuizQuestionTaskResponse(error: error))
            }
        }
    }

    private func executeGetQuizResults(_ request: URLRequest, completionHandler: @escaping QuizResultsQueryCompletionHandler) {
        let dispatchHandlerOnMainQueue = { response in
            DispatchQueue.main.async {
                completionHandler(response)
            }
        }

        self.networkClient.execute(request) { response in
            if let error = response.error {
                dispatchHandlerOnMainQueue(QuizResultsTaskResponse(error: error))
                return
            }

            let data = response.data!
            do {
                let parsedResponse = try self.parseQuizResults(data)
                dispatchHandlerOnMainQueue(QuizResultsTaskResponse(data: parsedResponse))
            } catch {
                dispatchHandlerOnMainQueue(QuizResultsTaskResponse(error: error))
            }
        }
    }

    class PIIPattern {
        let pattern: String
        let replaceBy: String

        init(pattern: String, replaceBy: String) {
            self.pattern = pattern
            self.replaceBy = replaceBy
        }
    }

    let PIIPatterns = [
        // Email
        PIIPattern(pattern: #"[\w\-+\\.]+@([\w-]+\.)+[\w-]{2,4}"#, replaceBy: "<email_omitted>"),
        // Phone
        PIIPattern(pattern: #"^(?:\+\d{11,12}|\+\d{1,3}\s\d{3}\s\d{3}\s\d{3,4}|\(\d{3}\)\d{7}|\(\d{3}\)\s\d{3}\s\d{4}|\(\d{3}\)\d{3}-\d{4}|\(\d{3}\)\s\d{3}-\d{4})$"#, replaceBy: "<phone_omitted>"),
        // Visa, Mastercard, Amex, Discover, JCB and Diners Club, regex source: https://www.regular-expressions.info/creditcard.html
        PIIPattern(pattern: #"^(?:4[0-9]{15}|(?:5[1-5][0-9]{2}|222[1-9]|22[3-9][0-9]|2[3-6][0-9]{2}|27[01][0-9]|2720)[0-9]{12}|3[47][0-9]{13}|3(?:0[0-5]|[68][0-9])[0-9]{11}|6(?:011|5[0-9]{2})[0-9]{12}|(?:2131|1800|35\d{3})\d{11})$"#, replaceBy: "<credit_omitted>")
    ]

    private func containsPII(query: String, pattern: String) -> Bool {
        return query.range(
            of: pattern,
            options: .regularExpression
        ) != nil
    }

    private func getQueryParams(request: URLRequest) -> [String: String]? {
        guard let url = request.url, let components = URLComponents(url: url, resolvingAgainstBaseURL: false), let queryItems = components.queryItems else {
            return nil
        }

        var keyValuePairs = [String: String]()
        for item in queryItems {
            if let name = item.name.removingPercentEncoding, let value = item.value?.removingPercentEncoding {
                keyValuePairs[name] = value
            }
        }

        return keyValuePairs
    }

    private func replacePathParam(request: URLRequest, name: String, newValue: String) -> URLRequest {
        guard var components = URLComponents(url: request.url!, resolvingAgainstBaseURL: false) else {
            return request // Return if URL components cannot be created
        }

        var newRequest = request

        // Check if the path contains the parameter placeholder
        var path = components.path
        if path.contains(name) {
            path = path.replacingOccurrences(of: name, with: newValue)
            components.path = path
            newRequest.url = components.url
        }

        return newRequest
    }

    private func replaceQueryParamValue(request: URLRequest, name: String, newValue: String) -> URLRequest {
        guard var components = URLComponents(url: request.url!, resolvingAgainstBaseURL: false) else {
            return request // Return if URL components cannot be created
        }

        var newRequest = request

        if var queryItems = components.queryItems {
            // Find and replace all occurrences of the query parameter by name
            for (index, item) in queryItems.enumerated() where item.name == name {
                queryItems[index].value = newValue
            }

            components.queryItems = queryItems // Update the query items with replaced values
            newRequest.url = components.url // Update the URL of the new request
        } else {
            // Add the query parameter if it doesn't exist
            components.queryItems = [URLQueryItem(name: name, value: newValue)]
            newRequest.url = components.url // Update the URL of the new request
        }

        return newRequest
    }

    public func obfuscatePIIRequest(request: URLRequest) -> URLRequest {
        let paths = request.url?.path.components(separatedBy: "/")
        let params = getQueryParams(request: request)

        var obfuscatedRequest = request

        for pattern in PIIPatterns {
            for path in paths ?? [] where containsPII(query: path, pattern: pattern.pattern) {
                obfuscatedRequest = replacePathParam(request: obfuscatedRequest, name: path, newValue: pattern.replaceBy)
            }
            for (key, value) in params ?? [:] where containsPII(query: value, pattern: pattern.pattern) {
                obfuscatedRequest = replaceQueryParamValue(request: obfuscatedRequest, name: key, newValue: pattern.replaceBy)
            }
        }

        return obfuscatedRequest
    }

    private func executeTracking(_ request: URLRequest, event eventName: CIOTrackingEventName, completionHandler: TrackingCompletionHandler?) {
        let dispatchHandlerOnMainQueue = { response in
            DispatchQueue.main.async {
                completionHandler?(response)
            }
        }

        // PII detection & request obfuscation
        let requestWithoutPII = obfuscatePIIRequest(request: request)

        // In debug mode the event is recorded with the request as it is sent, which is the obfuscated one. Nothing is recorded otherwise.
        // The recorder is captured instead of self, so that a request in flight does not keep the client alive.
        let debugRecorder = self.config.debugMode ? self.debugRecorder : nil
        let pendingDebugEvent = debugRecorder?.begin(name: eventName, request: requestWithoutPII)

        self.networkClient.execute(requestWithoutPII) { response in
            if let debugRecorder = debugRecorder, let pendingDebugEvent = pendingDebugEvent {
                // The listeners are put on the main queue here, ahead of the completion handler below, and are therefore called first
                debugRecorder.finish(pendingDebugEvent, with: response)
            }

            if let error = response.error {
                dispatchHandlerOnMainQueue(TrackingTaskResponse(error: error))
                return
            }

            let data = response.data!
            dispatchHandlerOnMainQueue(TrackingTaskResponse(data: data))
        }
    }

    private func parseAutocomplete(_ autocompleteResponseData: Data) throws -> CIOAutocompleteResponse {
        return try self.autocompleteParser.parse(autocompleteResponseData: autocompleteResponseData)
    }

    private func parseSearch(_ searchResponseData: Data) throws -> CIOSearchResponse {
        return try self.searchParser.parse(searchResponseData: searchResponseData)
    }

    private func parseBrowse(_ browseResponseData: Data) throws -> CIOBrowseResponse {
        return try self.browseParser.parse(browseResponseData: browseResponseData)
    }

    private func parseBrowseFacets(_ browseFacetsResponseData: Data) throws -> CIOBrowseFacetsResponse {
        return try self.browseFacetsParser.parse(browseFacetsResponseData: browseFacetsResponseData)
    }

    private func parseBrowseFacetOptions(_ browseFacetOptionsResponseData: Data) throws -> CIOBrowseFacetOptionsResponse {
        return try self.browseFacetOptionsParser.parse(browseFacetOptionsResponseData: browseFacetOptionsResponseData)
    }

    private func parseRecommendations(_ recommendationsResponseData: Data) throws -> CIORecommendationsResponse {
        return try self.recommendationsParser.parse(recommendationsResponseData: recommendationsResponseData)
    }

    private func parseQuizQuestion(_ quizQuestionResponseData: Data) throws -> CIOQuizQuestionResponse {
        return try self.quizQuestionParser.parse(quizQuestionResponseData: quizQuestionResponseData)
    }

    private func parseQuizResults(_ quizResultsResponseData: Data) throws -> CIOQuizResultsResponse {
        return try self.quizResultsParser.parse(quizResultsResponseData: quizResultsResponseData)
    }

    // MARK: CIOSessionManagerDelegate

    public func sessionDidChange(from: Int, to: Int) {
        self.trackSessionStart(session: to)
    }

}
// swiftlint:enable type_body_length file_length
