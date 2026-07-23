/**
 * CaseSentimentAnalyzer
 *
 * Invocable Apex action that analyzes free-text case descriptions and returns:
 *   - sentiment (Positive / Neutral / Negative)
 *   - a normalized sentiment score (-1.00 to 1.00)
 *   - an urgency rating (1-5)
 *   - whether the case needs escalation
 *   - a suggested AI priority (Low / Medium / High / Critical)
 *
 * This ships with a fast, dependency-free rule-based analyzer so the Flow works
 * immediately with no external setup. If you have Einstein Prompt Builder /
 * Agentforce enabled, see callPromptTemplate() below for the swap-in to call a
 * real generative model instead of the rule-based scorer.
 */
public with sharing class CaseSentimentAnalyzer {

    public class Request {
        @InvocableVariable(required=true label='Case Text')
        public String caseText;
    }

    public class Result {
        @InvocableVariable(label='Sentiment')
        public String sentiment;

        @InvocableVariable(label='Sentiment Score')
        public Decimal sentimentScore;

        @InvocableVariable(label='Urgency (1-5)')
        public Integer urgency;

        @InvocableVariable(label='Needs Escalation')
        public Boolean needsEscalation;

        @InvocableVariable(label='AI Priority')
        public String aiPriority;
    }

    private static final Set<String> NEGATIVE_WORDS = new Set<String>{
        'angry', 'frustrated', 'unacceptable', 'terrible', 'worst', 'refund',
        'cancel', 'disappointed', 'furious', 'broken', 'failed', 'failure',
        'scam', 'useless', 'horrible', 'awful', 'complain', 'complaint',
        'lawsuit', 'sue', 'disgusted', 'ridiculous', 'unhappy', 'delay',
        'delayed', 'waiting', 'ignored', 'not working', 'never again'
    };

    private static final Set<String> POSITIVE_WORDS = new Set<String>{
        'thank', 'thanks', 'great', 'excellent', 'love', 'happy', 'appreciate',
        'awesome', 'wonderful', 'perfect', 'fantastic', 'pleased', 'satisfied',
        'good', 'resolved', 'helpful'
    };

    private static final Set<String> URGENT_WORDS = new Set<String>{
        'immediately', 'urgent', 'asap', 'emergency', 'critical', 'today',
        'right now'
    };

    @InvocableMethod(
        label='Analyze Case Sentiment'
        description='Analyzes case description text and returns sentiment, urgency and an escalation flag for use in Flow.'
        category='Case Management'
    )
    public static List<Result> analyze(List<Request> requests) {
        List<Result> results = new List<Result>();
        for (Request req : requests) {
            results.add(analyzeSingle(req.caseText));
        }
        return results;
    }

    @TestVisible
    private static Result analyzeSingle(String text) {
        Result res = new Result();

        if (String.isBlank(text)) {
            res.sentiment = 'Neutral';
            res.sentimentScore = 0;
            res.urgency = 1;
            res.needsEscalation = false;
            res.aiPriority = 'Low';
            return res;
        }

        String lowerText = text.toLowerCase();
        Integer negCount = countMatches(lowerText, NEGATIVE_WORDS);
        Integer posCount = countMatches(lowerText, POSITIVE_WORDS);
        Integer urgentCount = countMatches(lowerText, URGENT_WORDS);

        Integer exclaimCount = countChar(text, '!');
        Integer capsWordCount = countShoutingWords(text);

        Decimal rawScore = (posCount - negCount - (capsWordCount > 0 ? 1 : 0));
        Decimal maxSignal = Math.max(1, posCount + negCount);
        Decimal normalizedScore = rawScore / maxSignal;
        if (normalizedScore > 1) {
            normalizedScore = 1;
        }
        if (normalizedScore < -1) {
            normalizedScore = -1;
        }
        res.sentimentScore = normalizedScore.setScale(2);

        if (normalizedScore <= -0.2) {
            res.sentiment = 'Negative';
        } else if (normalizedScore >= 0.2) {
            res.sentiment = 'Positive';
        } else {
            res.sentiment = 'Neutral';
        }

        Integer urgency = 1 + urgentCount
            + (exclaimCount > 1 ? 1 : 0)
            + (capsWordCount > 0 ? 1 : 0)
            + (negCount > 2 ? 1 : 0);
        if (urgency > 5) {
            urgency = 5;
        }
        res.urgency = urgency;

        res.needsEscalation = (res.sentiment == 'Negative' && urgency >= 3);

        if (res.needsEscalation) {
            res.aiPriority = urgency >= 5 ? 'Critical' : 'High';
        } else if (res.sentiment == 'Negative') {
            res.aiPriority = 'Medium';
        } else {
            res.aiPriority = 'Low';
        }

        return res;
    }

    private static Integer countMatches(String lowerText, Set<String> words) {
        Integer count = 0;
        for (String w : words) {
            if (lowerText.contains(w)) {
                count++;
            }
        }
        return count;
    }

    private static Integer countChar(String text, String ch) {
        Integer count = 0;
        for (Integer i = 0; i < text.length(); i++) {
            if (text.substring(i, i + 1) == ch) {
                count++;
            }
        }
        return count;
    }

    private static Integer countShoutingWords(String text) {
        Integer count = 0;
        for (String word : text.split(' ')) {
            if (word.length() > 2 && word == word.toUpperCase() && word != word.toLowerCase()) {
                count++;
            }
        }
        return count;
    }

    /**
     * OPTIONAL: swap-in for a real Einstein Prompt Template call instead of the
     * rule-based scorer above. Requires a Prompt Template created in
     * Setup -> Prompt Builder with an input variable bound to Case.Description,
     * and a response schema of { "sentiment": "...", "urgency": n }.
     *
     * Uncomment and wire this into analyze() once your template is published:
     *
     * private static Result callPromptTemplate(String caseText) {
     *     ConnectApi.EinsteinPromptTemplateGenerationsInput request =
     *         new ConnectApi.EinsteinPromptTemplateGenerationsInput();
     *     ConnectApi.WrappedValue inputValue = new ConnectApi.WrappedValue();
     *     inputValue.value = caseText;
     *     request.inputParams = new Map<String, ConnectApi.WrappedValue>{
     *         'Input:CaseDescription' => inputValue
     *     };
     *     ConnectApi.EinsteinPromptTemplateGenerationsRepresentation response =
     *         ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(
     *             'Case_Analysis_Prompt', request
     *         );
     *     String jsonBody = response.generations[0].text;
     *     Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(jsonBody);
     *     // ... map parsed values into a Result, same as analyzeSingle() does
     *     return null;
     * }
     */
}
