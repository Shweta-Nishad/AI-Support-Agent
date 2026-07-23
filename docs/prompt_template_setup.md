# Optional: Einstein Prompt Builder Setup

The project works out of the box with a rule-based sentiment engine in
`CaseSentimentAnalyzer.cls` (no external AI dependency, no extra setup).

If you want to demo real Generative AI / Agentforce instead, add a Prompt
Template like this:

1. Setup -> Prompt Builder -> New Prompt Template -> **Flex** template.
2. Name it `Case_Analysis_Prompt`.
3. Add a text input variable named `CaseDescription`.
4. Prompt text:

   ```
   Analyze the following customer support case description.
   Respond with ONLY a JSON object, no other text, in this exact shape:
   {"sentiment": "Positive" | "Neutral" | "Negative", "urgency": 1-5}

   Case description: {{{CaseDescription}}}
   ```

5. Save and Activate the template.
6. In `CaseSentimentAnalyzer.cls`, uncomment the `callPromptTemplate()` method
   at the bottom of the file and wire it into `analyze()` in place of
   `analyzeSingle()`.
7. Assign the `PromptTemplateUser` (or equivalent Prompt Builder) permission
   to any user/profile that will trigger case creation.

Keep the rule-based version as a fallback path (e.g. wrap the callout in a
try/catch and fall back to `analyzeSingle()` on any exception) so the demo
never breaks if the model call fails or times out.
