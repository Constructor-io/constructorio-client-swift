//
//  ConstructorIOQuizzesTests.swift
//  AutocompleteClientTests
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import ConstructorAutocomplete
import OHHTTPStubs
import OHHTTPStubsSwift
import XCTest

class ConstructorIOQuizTests: XCTestCase {

    var constructor: ConstructorIO!
    var quizSessionID = "session-id"
    var quizVersionID = "dd10eea4-f765-4bb1-b8e5-46b09a190cfe"

    override func setUp() {
        super.setUp()
        self.constructor = ConstructorIO(config: ConstructorIOConfig(apiKey: "ZqXaOfXuBWD4s3XzCI1q", baseURL: "https://quizzes.cnstrc.com"))
    }

    override func tearDown() {
        HTTPStubs.removeAllStubs()
        super.tearDown()
    }

    func testQuizNextQuestion_CreatesValidRequest() {
        let query = CIOQuizQuery(quizID: "test-quiz", answers: [["1"], ["2"]], quizVersionID: self.quizVersionID, quizSessionID: self.quizSessionID)

        let builder = CIOBuilder(expectation: "Calling Quiz Question should send a valid request.", builder: http(200))
        stub(regex("https://quizzes.cnstrc.com/v1/quizzes/test-quiz/next?_dt=\(kRegexTimestamp)&a=1&a=2&c=\(kRegexVersion)&i=\(kRegexClientID)&key=ZqXaOfXuBWD4s3XzCI1q&quiz_session_id=\(self.quizSessionID)&quiz_version_id=\(self.quizVersionID)&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), builder.create())

        self.constructor.getQuizNextQuestion(forQuery: query, completionHandler: { response in })
        self.wait(for: builder.expectation)
    }

    func testQuizResults_CreatesValidRequest() {
        let query = CIOQuizQuery(quizID: "test-quiz", answers: [["1"], ["2"]], quizVersionID: self.quizVersionID, quizSessionID: self.quizSessionID)

        let builder = CIOBuilder(expectation: "Calling Quiz Results should send a valid request.", builder: http(200))
        stub(regex("https://quizzes.cnstrc.com/v1/quizzes/test-quiz/results?_dt=\(kRegexTimestamp)&a=1&a=2&c=\(kRegexVersion)&i=\(kRegexClientID)&key=ZqXaOfXuBWD4s3XzCI1q&quiz_session_id=\(self.quizSessionID)&quiz_version_id=\(self.quizVersionID)&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), builder.create())

        self.constructor.getQuizResults(forQuery: query, completionHandler: { response in })
        self.wait(for: builder.expectation)
    }

    func testQuizNextQuestion_WithValidRequest_ReturnsNonNilResponse() {
        let expectation = self.expectation(description: "Calling Quiz Question with valid parameters should return a non-nil response.")

        let query = CIOQuizQuery(quizID: "test-quiz", answers: [["1"]])

        let dataToReturn = TestResource.load(name: TestResource.Response.quizQuestionJSONFilename)
        stub(regex("https://quizzes.cnstrc.com/v1/quizzes/test-quiz/next?_dt=\(kRegexTimestamp)&a=1&c=\(kRegexVersion)&i=\(kRegexClientID)&key=ZqXaOfXuBWD4s3XzCI1q&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), http(200, data: dataToReturn))

        self.constructor.getQuizNextQuestion(forQuery: query, completionHandler: { response in
            XCTAssertNotNil(response.data, "Calling Quiz Question with valid parameters should return a non-nil response.")
            XCTAssertNotNil(response.data?.nextQuestion?.options, "Calling Quiz Question with valid parameters should return a non-nil options response.")
            XCTAssertEqual(response.data?.nextQuestion?.images?.primaryUrl, "https://example.com/image")
            XCTAssertNil(response.data?.nextQuestion?.images?.secondaryUrl, "Calling Quiz Question with valid parameters should return a nil for secondary image url.")

            expectation.fulfill()
        })
        self.wait(for: expectation)
    }

    func testQuizNextQuestion_WithNullNextQuestion_ReturnsResponseWithoutNextQuestion() {
        let expectation = self.expectation(description: "Calling Quiz Question with no questions left should return a response without a next question.")

        let query = CIOQuizQuery(quizID: "test-quiz", answers: [["1"]])

        let dataToReturn = Data("""
        {
          "next_question": null,
          "total_questions": 1,
          "quiz_version_id": "\(self.quizVersionID)",
          "quiz_session_id": "\(self.quizSessionID)",
          "quiz_id": "test-quiz"
        }
        """.utf8)
        stub(regex("https://quizzes.cnstrc.com/v1/quizzes/test-quiz/next?_dt=\(kRegexTimestamp)&a=1&c=\(kRegexVersion)&i=\(kRegexClientID)&key=ZqXaOfXuBWD4s3XzCI1q&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), http(200, data: dataToReturn))

        self.constructor.getQuizNextQuestion(forQuery: query, completionHandler: { response in
            XCTAssertNil(response.error, "The end of the quiz should not be an error.")
            XCTAssertNotNil(response.data, "The end of the quiz should return a non-nil response.")
            XCTAssertNil(response.data?.nextQuestion, "The next question should be nil when no questions are left.")
            XCTAssertEqual(response.data?.quizVersionID, self.quizVersionID)
            XCTAssertEqual(response.data?.quizSessionID, self.quizSessionID)
            XCTAssertEqual(response.data?.quizID, "test-quiz")
            expectation.fulfill()
        })
        self.wait(for: expectation)
    }

    func testQuizNextQuestion_WithMissingNextQuestion_ReturnsResponseWithoutNextQuestion() {
        let expectation = self.expectation(description: "Calling Quiz Question should return a response without a next question if the API leaves it out.")

        let query = CIOQuizQuery(quizID: "test-quiz", answers: [["1"]])

        let dataToReturn = Data("{ \"quiz_id\": \"test-quiz\" }".utf8)
        stub(regex("https://quizzes.cnstrc.com/v1/quizzes/test-quiz/next?_dt=\(kRegexTimestamp)&a=1&c=\(kRegexVersion)&i=\(kRegexClientID)&key=ZqXaOfXuBWD4s3XzCI1q&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), http(200, data: dataToReturn))

        self.constructor.getQuizNextQuestion(forQuery: query, completionHandler: { response in
            XCTAssertNil(response.error, "A response without a next question should not be an error.")
            XCTAssertNotNil(response.data, "A response without a next question should return a non-nil response.")
            XCTAssertNil(response.data?.nextQuestion, "The next question should be nil when the API leaves it out.")
            expectation.fulfill()
        })
        self.wait(for: expectation)
    }

    func testQuizNextQuestion_WithNextQuestionWithoutID_ReturnsInvalidResponseError() {
        let expectation = self.expectation(description: "Calling Quiz Question should return an error if the next question has no id.")

        let query = CIOQuizQuery(quizID: "test-quiz", answers: [["1"]])

        let dataToReturn = Data("{ \"next_question\": { \"title\": \"Question without an id\" }, \"quiz_id\": \"test-quiz\" }".utf8)
        stub(regex("https://quizzes.cnstrc.com/v1/quizzes/test-quiz/next?_dt=\(kRegexTimestamp)&a=1&c=\(kRegexVersion)&i=\(kRegexClientID)&key=ZqXaOfXuBWD4s3XzCI1q&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), http(200, data: dataToReturn))

        self.constructor.getQuizNextQuestion(forQuery: query, completionHandler: { response in
            XCTAssertNil(response.data, "A question that can't be parsed should not look like the end of the quiz.")
            XCTAssertEqual((response.error as? CIOError)?.errorType, .invalidResponse)
            expectation.fulfill()
        })
        self.wait(for: expectation)
    }

    func testQuizNextQuestion_WithNextQuestionThatIsNotAnObject_ReturnsInvalidResponseError() {
        let expectation = self.expectation(description: "Calling Quiz Question should return an error if the next question is not a JSON object.")

        let query = CIOQuizQuery(quizID: "test-quiz", answers: [["1"]])

        let dataToReturn = Data("{ \"next_question\": \"not an object\", \"quiz_id\": \"test-quiz\" }".utf8)
        stub(regex("https://quizzes.cnstrc.com/v1/quizzes/test-quiz/next?_dt=\(kRegexTimestamp)&a=1&c=\(kRegexVersion)&i=\(kRegexClientID)&key=ZqXaOfXuBWD4s3XzCI1q&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), http(200, data: dataToReturn))

        self.constructor.getQuizNextQuestion(forQuery: query, completionHandler: { response in
            XCTAssertNil(response.data, "A question that can't be parsed should not look like the end of the quiz.")
            XCTAssertEqual((response.error as? CIOError)?.errorType, .invalidResponse)
            expectation.fulfill()
        })
        self.wait(for: expectation)
    }

    func testQuizNextQuestion_WithJSONThatIsNotAnObject_ReturnsInvalidResponseError() {
        let expectation = self.expectation(description: "Calling Quiz Question should return an error if the response is not a JSON object.")

        let query = CIOQuizQuery(quizID: "test-quiz", answers: [["1"]])

        let dataToReturn = Data("[]".utf8)
        stub(regex("https://quizzes.cnstrc.com/v1/quizzes/test-quiz/next?_dt=\(kRegexTimestamp)&a=1&c=\(kRegexVersion)&i=\(kRegexClientID)&key=ZqXaOfXuBWD4s3XzCI1q&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), http(200, data: dataToReturn))

        self.constructor.getQuizNextQuestion(forQuery: query, completionHandler: { response in
            XCTAssertNil(response.data, "A response that can't be parsed should not look like the end of the quiz.")
            XCTAssertEqual((response.error as? CIOError)?.errorType, .invalidResponse)
            expectation.fulfill()
        })
        self.wait(for: expectation)
    }

    func testQuizResults_WithValidRequest_ReturnsNonNilResponse() {
        let expectation = self.expectation(description: "Calling Quiz Results with valid parameters should return a non-nil response.")

        let query = CIOQuizQuery(quizID: "test-quiz", answers: [["2"], ["2, 3"]])

        let dataToReturn = TestResource.load(name: TestResource.Response.quizResultsJSONFilename)
        stub(regex("https://quizzes.cnstrc.com/v1/quizzes/test-quiz/results?_dt=\(kRegexTimestamp)&a=2&a=2,%203&c=\(kRegexVersion)&i=\(kRegexClientID)&key=ZqXaOfXuBWD4s3XzCI1q&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), http(200, data: dataToReturn))

        self.constructor.getQuizResults(forQuery: query, completionHandler: { response in
            XCTAssertNotNil(response.data?.results, "Calling Quiz Results next with valid parameters should return a non-nil response.")
            expectation.fulfill()
        })
        self.wait(for: expectation)
    }

    func testQuizResults_WithValidRequest_ReturnsNonNilResponseWithRequestObject() {
        let expectation = self.expectation(description: "Calling Quiz Results with valid parameters should return a non-nil response with the request object.")

        let query = CIOQuizQuery(quizID: "test-quiz", answers: [["2"], ["2, 3"]])

        let dataToReturn = TestResource.load(name: TestResource.Response.quizResultsJSONFilename)
        stub(regex("https://quizzes.cnstrc.com/v1/quizzes/test-quiz/results?_dt=\(kRegexTimestamp)&a=2&a=2,%203&c=\(kRegexVersion)&i=\(kRegexClientID)&key=ZqXaOfXuBWD4s3XzCI1q&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), http(200, data: dataToReturn))

        self.constructor.getQuizResults(forQuery: query, completionHandler: { response in
            XCTAssertNotNil(response.data?.results, "Calling Quiz Results next with valid parameters should return a non-nil response with request object")
            XCTAssertEqual(response.data?.request["page"] as? Int, 1, "Valid page should be correctly parsed")
            XCTAssertEqual(response.data?.request["num_results_per_page"] as? Int, 20, "Valid num_results_per_page should be correctly parsed")
            expectation.fulfill()
        })
        self.wait(for: expectation)
    }

    func testQuizNextQuestion_ReturnsErrorObject_IfAPIReturnsInvalidResponse() {
        let expectation = self.expectation(description: "Calling Quiz Question returns non-nil error if API errors out.")

        let query = CIOQuizQuery(quizID: "test-quiz", answers: [["2"], ["2"]])
        stub(regex("https://quizzes.cnstrc.com/v1/quizzes/test-quiz/next?_dt=\(kRegexTimestamp)&a=2&a=2&c=\(kRegexVersion)&i=\(kRegexClientID)&key=ZqXaOfXuBWD4s3XzCI1q&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), http(404))

        self.constructor.getQuizNextQuestion(forQuery: query, completionHandler: { response in
            XCTAssertNotNil(response.error, "Quiz Question returns non-nil error if API errors out.")
            expectation.fulfill()
        })
        self.wait(for: expectation)
    }

    func testQuizResults_ReturnsErrorObject_IfAPIReturnsInvalidResponse() {
        let expectation = self.expectation(description: "Calling Quiz Results returns non-nil error if API errors out.")

        let query = CIOQuizQuery(quizID: "test-quiz", answers: [["1"], ["2"]])
        stub(regex("https://quizzes.cnstrc.com/v1/quizzes/test-quiz/results?_dt=\(kRegexTimestamp)&a=1&a=2&c=\(kRegexVersion)&i=\(kRegexClientID)&key=ZqXaOfXuBWD4s3XzCI1q&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), http(404))

        self.constructor.getQuizResults(forQuery: query, completionHandler: { response in
            XCTAssertNotNil(response.error, "Quiz Results returns non-nil error if API errors out.")
            expectation.fulfill()
        })
        self.wait(for: expectation)
    }
}
