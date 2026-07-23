/**
 * CaseSentimentController
 *
 * Apex controller backing the aiSupportChat and myCaseTracker LWCs.
 * Handles the chat turn-by-turn flow: analyzes each message, creates a Case
 * automatically when sentiment is negative, and appends follow-up messages
 * to an already-open case.
 */
public with sharing class CaseSentimentController {

    public class ChatResponse {
        @AuraEnabled public String reply;
        @AuraEnabled public String sentiment;
        @AuraEnabled public Integer urgency;
        @AuraEnabled public Boolean caseCreated;
        @AuraEnabled public String caseNumber;
        @AuraEnabled public Id caseId;
    }

    @AuraEnabled
    public static ChatResponse processMessage(String message, Id existingCaseId) {
        if (String.isBlank(message)) {
            throw new AuraHandledException('Message cannot be empty.');
        }

        ChatResponse response = new ChatResponse();

        CaseSentimentAnalyzer.Request req = new CaseSentimentAnalyzer.Request();
        req.caseText = message;
        CaseSentimentAnalyzer.Result analysis = CaseSentimentAnalyzer.analyze(
            new List<CaseSentimentAnalyzer.Request>{ req }
        )[0];

        response.sentiment = analysis.sentiment;
        response.urgency = analysis.urgency;
        response.caseCreated = false;

        try {
            if (existingCaseId != null) {
                Case existingCase = [
                    SELECT Id, CaseNumber, Description
                    FROM Case
                    WHERE Id = :existingCaseId
                    WITH SECURITY_ENFORCED
                    LIMIT 1
                ];
                existingCase.Description = (existingCase.Description == null ? '' : existingCase.Description + '\n\n')
                    + '[Follow-up]: ' + message;
                existingCase.Sentiment_Score__c = analysis.sentimentScore;
                existingCase.AI_Priority__c = analysis.aiPriority;
                existingCase.Needs_Escalation__c = analysis.needsEscalation;
                update existingCase;

                response.caseId = existingCase.Id;
                response.caseNumber = existingCase.CaseNumber;
            } else if (analysis.sentiment == 'Negative' || analysis.needsEscalation) {
                Case newCase = new Case();
                newCase.Subject = message.length() > 80 ? message.substring(0, 80) : message;
                newCase.Description = message;
                newCase.Origin = 'AI Chat';
                newCase.Sentiment_Score__c = analysis.sentimentScore;
                newCase.AI_Priority__c = analysis.aiPriority;
                newCase.Needs_Escalation__c = analysis.needsEscalation;
                insert newCase;

                response.caseCreated = true;
                response.caseId = newCase.Id;
                response.caseNumber = newCase.CaseNumber;
            }
        } catch (Exception e) {
            throw new AuraHandledException('Unable to save case: ' + e.getMessage());
        }

        response.reply = buildReply(analysis, response.caseCreated, response.caseNumber);
        return response;
    }

    private static String buildReply(CaseSentimentAnalyzer.Result analysis, Boolean caseCreated, String caseNumber) {
        String reply;
        if (analysis.needsEscalation) {
            reply = 'I understand this is frustrating, and I am escalating this to our senior support team right away.';
        } else if (analysis.sentiment == 'Negative') {
            reply = 'I am sorry for the trouble. I have logged your issue and our team will follow up soon.';
        } else {
            reply = 'Thanks for reaching out! Let me know if there is anything specific I can help you check on.';
        }
        if (caseCreated) {
            reply += ' Case #' + caseNumber + ' has been created for you.';
        }
        return reply;
    }

    @AuraEnabled(cacheable=true)
    public static List<Case> getMyCases(Id contactId) {
        return [
            SELECT Id, CaseNumber, Subject, Status, AI_Priority__c, Sentiment_Score__c,
                   Needs_Escalation__c, CreatedDate, LastModifiedDate
            FROM Case
            WHERE ContactId = :contactId
            WITH SECURITY_ENFORCED
            ORDER BY CreatedDate DESC
            LIMIT 50
        ];
    }

    @AuraEnabled(cacheable=true)
    public static Case getCaseStatus(Id caseId) {
        List<Case> results = [
            SELECT Id, CaseNumber, Subject, Status, AI_Priority__c, Sentiment_Score__c,
                   Needs_Escalation__c, Description, CreatedDate
            FROM Case
            WHERE Id = :caseId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
        return results.isEmpty() ? null : results[0];
    }
}
