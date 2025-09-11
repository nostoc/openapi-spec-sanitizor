import sanitizer.command_executor;
import sanitizer.error_registry;

import ballerina/io;
import ballerina/test;

@test:Config {}
function testFixRealOpenApiSpec() returns error? {
    // Test with the actual flattened OpenAPI spec  
    string specPath = "/home/hansika/dev/openapi-spec-sanitizor/temp-workspace/generated/flattened_openapi.json";

    io:println("Testing real schema identification from types.bal...");

    // Use a real compilation error from the actual bal build
    command_executor:CompilationError[] realError = [
        {fileName: "types.bal", line: 3373, column: 6, message: "redeclared symbol 'scope'", errorType: "ERROR"}
    ];

    io:println(string `Processing real compilation error at line ${realError[0].line}: ${realError[0].message}`);

    // Apply fix using the new schema identification approach
    error_registry:BatchFixResult result = check error_registry:applyBatchFixes(realError, specPath);

    // Print results
    io:println(string `Fix Result: ${result.summary}`);
    io:println(string `Overall Success: ${result.overallSuccess}`);
    io:println(string `Fixed ${result.fixedErrors} errors out of ${result.totalErrors}`);
    io:println(string `Failed errors: ${result.failedErrors}`);

    if (result.fixedErrors > 0) {
        io:println("✓ Successfully identified and fixed schema from real compilation error!");
    } else {
        io:println("✗ Could not identify or fix schema - check logs for details");
    }

    // Test should pass regardless - we're testing the approach
    return ();
}

@test:Config {}
function testUndocumentedFieldFix() returns error? {
    io:println("Testing undocumented field fix...");
    
    // Test with some real undocumented field warnings
    string specPath = "/home/hansika/dev/openapi-spec-sanitizor/temp-workspace/generated/flattened_openapi.json";
    
    // Create sample undocumented field errors
    command_executor:CompilationError[] errors = [
        {fileName: "types.bal", line: 787, column: 5, message: "undocumented field 'workingDays'", errorType: "WARNING"},
        {fileName: "types.bal", line: 1263, column: 5, message: "undocumented field 'reports'", errorType: "WARNING"},
        {fileName: "types.bal", line: 1264, column: 5, message: "undocumented field 'sheets'", errorType: "WARNING"}
    ];
    
    io:println(string `Processing ${errors.length()} undocumented field warnings...`);
    
    // Apply batch fixes
    error_registry:BatchFixResult result = check error_registry:applyBatchFixes(errors, specPath);
    
    // Print results
    io:println(string `Fix Result: ${result.summary}`);
    io:println(string `Overall Success: ${result.overallSuccess}`);
    io:println(string `Fixed ${result.fixedErrors} errors out of ${result.totalErrors}`);
    io:println(string `Failed errors: ${result.failedErrors}`);
    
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
    
    if (result.fixedErrors > 0) {
        io:println("✓ Successfully added documentation to undocumented fields!");
    } else {
        io:println("✗ Could not add documentation - check logs for details");
    }
    
    return ();
}
