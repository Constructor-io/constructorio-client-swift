//
//  QuizQuestionResponseParser.swift
//  AutocompleteClient
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import Foundation

class QuizQuestionResponseParser: AbstractQuizQuestionResponseParser {
    func parse(quizQuestionResponseData: Data) throws -> CIOQuizQuestionResponse {

        do {
            guard let json = try JSONSerialization.jsonObject(with: quizQuestionResponseData) as? JSONObject else {
                throw CIOError(errorType: .invalidResponse)
            }

            let quizVersionID = json["quiz_version_id"] as? String ?? ""
            let quizID = json["quiz_id"] as? String ?? ""
            let quizSessionID = json["quiz_session_id"] as? String ?? ""

            // The API sends null when the quiz has no more questions. A missing key is treated the same way.
            var nextQuestion: CIOQuizQuestion?
            if let nextQuestionObj = json["next_question"], !(nextQuestionObj is NSNull) {
                guard let nextQuestionJson = nextQuestionObj as? JSONObject,
                      let question = CIOQuizQuestion(json: nextQuestionJson) else {
                    throw CIOError(errorType: .invalidResponse)
                }
                nextQuestion = question
            }

            return CIOQuizQuestionResponse(
                nextQuestion: nextQuestion,
                quizVersionID: quizVersionID,
                quizSessionID: quizSessionID,
                quizID: quizID
            )
        } catch {
            throw CIOError(errorType: .invalidResponse)
        }

    }
}
