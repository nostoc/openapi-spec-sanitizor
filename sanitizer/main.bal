import ballerina/io;
import ballerina/log;
import sanitizer.command_executor;
import sanitizer.error_registry;
import sanitizer.llm_service;
import sanitizer.user_interaction;

public function main() returns error? {
    log:printInfo("Starting OpenAPI Spec Sanitizer with LLM integration");
    
    // Initialize LLM service
    llm_service:LLMServiceError? initResult = llm_service:initLLMService();
    if (initResult is llm_service:LLMServiceError) {
        log:printWarn(string `Failed to initialize LLM service: ${initResult.message()}`);
        log:printWarn("Proceeding without LLM capabilities");
    }
    
    // Example workflow - this should be adapted based on your actual use case
    string specFilePath = "temp-workspace/generated/flattened_openapi.json";
    string projectPath = "temp-workspace/generated/ballerina";
    
    // Step 1: Build and get compilation errors
    log:printInfo("Building Ballerina project to identify errors...");
    command_executor:CommandResult buildResult = command_executor:executeBalBuild(projectPath);
    
    if (buildResult.compilationErrors.length() == 0) {
        io:println(" No compilation errors found. Build successful!");
        return;
    }
    
    log:printInfo(string `Found ${buildResult.compilationErrors.length()} compilation errors`);
    
    // Step 2: Route errors by strategy
    map<command_executor:CompilationError[]> categorizedErrors = error_registry:routeErrorsByStrategy(buildResult.compilationErrors);
    
    int totalFixed = 0;
    int totalProcessed = 0;
    
    // Step 3: Handle each category of errors
    foreach string strategy in categorizedErrors.keys() {
        command_executor:CompilationError[]? errors = categorizedErrors[strategy];
        if (errors is command_executor:CompilationError[]) {
            totalProcessed += errors.length();
            
            match strategy {
                "PROGRAMMATIC_SPEC_FIX" => {
                    log:printInfo(string `Processing ${errors.length()} redeclared symbol errors programmatically`);
                    error_registry:BatchFixResult|error_registry:ErrorRegistryError batchResult = error_registry:applyBatchFixes(errors, specFilePath);
                    if (batchResult is error_registry:BatchFixResult) {
                        totalFixed += batchResult.fixedErrors;
                        io:println(batchResult.summary);
                    } else {
                        log:printError(string `Failed to apply programmatic fixes: ${batchResult.message()}`);
                    }
                }
                "LLM_SPEC_FIX" => {
                    log:printInfo(string `Processing ${errors.length()} undocumented field warnings with LLM`);
                    int llmFixed = handleUndocumentedFieldsWithLLM(errors, specFilePath);
                    totalFixed += llmFixed;
                }
                "USER_PROMPT_REQUIRED" => {
                    log:printInfo(string `Processing ${errors.length()} unknown errors - user prompt required`);
                    int promptFixed = handleUnknownErrorsWithPrompt(errors, projectPath);
                    totalFixed += promptFixed;
                }
                _ => {
                    log:printWarn(string `Unsupported error handling strategy: ${strategy}`);
                }
            }
        }
    }
    
    // Step 4: Display final results
    user_interaction:displayFixResults(totalFixed, totalProcessed);
    
    log:printInfo("OpenAPI Spec Sanitizer completed");
}

# Handle undocumented field warnings using LLM
#
# + errors - Array of undocumented field errors
# + specFilePath - Path to the OpenAPI spec file
# + return - Number of errors fixed
function handleUndocumentedFieldsWithLLM(command_executor:CompilationError[] errors, string specFilePath) returns int {
    int fixedCount = 0;
    
    foreach command_executor:CompilationError err in errors {
        string fieldName = error_registry:extractTargetSymbol(err.message);
        if (fieldName != "") {
            // Generate context for the field
            string context = llm_service:generateFieldContext(fieldName, "UnknownSchema", "");
            
            // Generate description using LLM
            string|llm_service:LLMServiceError description = llm_service:generateFieldDescription(fieldName, context);
            if (description is string) {
                // Apply the fix to the spec (reuse existing logic)
                error_registry:FixResult|error_registry:ErrorRegistryError fixResult = error_registry:applyAddFieldDocumentationFix(fieldName, specFilePath);
                if (fixResult is error_registry:FixResult && fixResult.success) {
                    fixedCount += 1;
                    log:printInfo(string `Fixed undocumented field '${fieldName}' with LLM-generated description`);
                } else {
                    log:printWarn(string `Failed to apply fix for field '${fieldName}'`);
                }
            } else {
                log:printWarn(string `Failed to generate description for field '${fieldName}': ${description.message()}`);
            }
        }
    }
    
    return fixedCount;
}

# Handle unknown errors with user prompt
#
# + errors - Array of unknown compilation errors  
# + projectPath - Path to the Ballerina project
# + return - Number of errors fixed (0 for now, as we don't actually fix them yet)
function handleUnknownErrorsWithPrompt(command_executor:CompilationError[] errors, string projectPath) returns int {
    // Prompt user about unknown errors
    user_interaction:UserResponse|user_interaction:UserInteractionError response = user_interaction:promptUserForUnknownErrors(errors);
    
    if (response is user_interaction:UserResponse) {
        if (response.accepted) {
            // User wants to try LLM fixes for Ballerina code
            log:printInfo("User accepted LLM-based Ballerina code fixes");
            
            // Extract error messages
            string[] errorMessages = [];
            foreach command_executor:CompilationError err in errors {
                errorMessages.push(err.message);
            }
            
            // Generate fix suggestions using LLM
            string[]|llm_service:LLMServiceError suggestions = llm_service:generateBallerinaDixSuggestions(errorMessages, "Ballerina OpenAPI generated code");
            if (suggestions is string[]) {
                io:println("\n> LLM Suggestions for fixing these errors:");
                foreach int i in 0 ..< suggestions.length() {
                    io:println(string `${i + 1}. ${suggestions[i]}`);
                }
                io:println("\n   Please review and apply these suggestions manually.");
            } else {
                log:printError(string `Failed to generate LLM suggestions: ${suggestions.message()}`);
            }
            
            return 0; // We don't automatically apply the suggestions yet
        } else {
            log:printInfo("User declined LLM-based fixes");
        }
    } else {
        log:printError(string `Failed to get user response: ${response.message()}`);
    }
    
    return 0;
}