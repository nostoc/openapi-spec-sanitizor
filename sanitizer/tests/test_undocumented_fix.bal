import sanitizer.error_registry;
import sanitizer.command_executor;
import ballerina/io;

public function main() returns error? {
    // Test with some real undocumented field warnings
    string specPath = "/home/hansika/dev/openapi-spec-sanitizor/temp-workspace/generated/flattened_openapi.json";
    
    io:println("=== Testing Undocumented Field Fix ===");
    io:println(string `Target spec: ${specPath}`);
    
    // Create sample undocumented field errors based on what we saw in bal build
    command_executor:CompilationError[] errors = [
        {fileName: "types.bal", line: 787, column: 5, message: "undocumented field 'workingDays'", errorType: "WARNING"},
        {fileName: "types.bal", line: 1263, column: 5, message: "undocumented field 'reports'", errorType: "WARNING"},
        {fileName: "types.bal", line: 1264, column: 5, message: "undocumented field 'sheets'", errorType: "WARNING"},
        {fileName: "types.bal", line: 1265, column: 5, message: "undocumented field 'folders'", errorType: "WARNING"},
        {fileName: "types.bal", line: 1266, column: 5, message: "undocumented field 'sights'", errorType: "WARNING"}
    ];
    
    io:println(string `Processing ${errors.length()} undocumented field warnings...`);
    
    // Apply batch fixes
    error_registry:BatchFixResult|error_registry:ErrorRegistryError result = error_registry:applyBatchFixes(errors, specPath);
    
    if (result is error_registry:BatchFixResult) {
        io:println("\n=== Fix Results ===");
        io:println(string `Overall Success: ${result.overallSuccess}`);
        io:println(string `Total Errors: ${result.totalErrors}`);
        io:println(string `Fixed: ${result.fixedErrors}`);
        io:println(string `Failed: ${result.failedErrors}`);
        io:println(string `Summary: ${result.summary}`);
        
        io:println("\n=== Individual Results ===");
        foreach var fixResult in result.individualResults {
            string status = fixResult.success ? "✓" : "✗";
            io:println(string `${status} ${fixResult.fixDescription}`);
            if (!fixResult.success) {
                string? errorMsg = fixResult.errorMessage;
                if (errorMsg is string) {
                    io:println(string `   Error: ${errorMsg}`);
                }
            }
        }
    } else {
        io:println(string `Error running sanitizer: ${result.message()}`);
        return result;
    }
    
    io:println("\n=== Testing Compilation After Fix ===");
    io:println("Run 'cd ../temp-workspace/generated/ballerina && bal build' to see if warnings are reduced");
}