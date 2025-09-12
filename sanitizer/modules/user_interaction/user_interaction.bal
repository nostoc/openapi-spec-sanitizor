import ballerina/io;
import ballerina/log;
import sanitizer.command_executor;

public type UserInteractionError distinct error;

# User's response to a prompt
public type UserResponse record {|
    boolean accepted;
    string input;
|};

# Prompt user about unknown errors and whether to attempt LLM fixes
#
# + unknownErrors - Array of unmatched compilation errors
# + return - User response indicating whether to proceed with LLM fixes
public function promptUserForUnknownErrors(command_executor:CompilationError[] unknownErrors) returns UserResponse|UserInteractionError {
    log:printInfo("Prompting user about unknown errors");

    io:println("========================================");
    io:println("⚠️  Found some unknown compilation errors:");
    io:println("========================================");
    
    foreach int i in 0 ..< unknownErrors.length() {
        command_executor:CompilationError err = unknownErrors[i];
        io:println(string `${i + 1}. ${err.fileName}:${err.line} - ${err.message}`);
    }
    
    io:println("\n❓ These errors can't be fixed automatically in the OpenAPI spec.");
    io:println("   Would you like me to try fixing them in the Ballerina code using LLM?");
    io:print("   Enter 'y' for yes, 'n' for no: ");
    
    string|error userInput = io:readln();
    if (userInput is error) {
        return error UserInteractionError("Failed to read user input", userInput);
    }
    
    string input = userInput.trim().toLowerAscii();
    boolean accepted = input == "y" || input == "yes";
    
    if (accepted) {
        io:println("✅ Proceeding with LLM-based Ballerina code fixes...");
    } else {
        io:println("❌ Skipping LLM fixes. Please fix these errors manually.");
    }
    
    return {
        accepted: accepted,
        input: userInput
    };
}

# Display success message for completed fixes
#
# + fixedCount - Number of errors fixed
# + totalCount - Total number of errors
public function displayFixResults(int fixedCount, int totalCount) {
    io:println("========================================");
    if (fixedCount == totalCount) {
        io:println(string `✅ Successfully fixed all ${totalCount} errors!`);
    } else if (fixedCount > 0) {
        io:println(string `✅ Fixed ${fixedCount}/${totalCount} errors.`);
        io:println(string `❌ ${totalCount - fixedCount} errors still need manual attention.`);
    } else {
        io:println(string `❌ Unable to fix any of the ${totalCount} errors automatically.`);
        io:println("   Please review and fix them manually.");
    }
    io:println("========================================");
}