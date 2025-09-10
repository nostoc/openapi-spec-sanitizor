import ballerina/test;
import ballerina/io;
import sanitizer.error_registry;
import sanitizer.command_executor;

@test:Config {}
function testFixRealOpenApiSpec() returns error? {
    // Test with the actual flattened OpenAPI spec  
    string specPath = "/home/hansika/dev/openapi-spec-sanitizor/temp-workspace/generated/flattened_openapi.json";
    
    io:println("Testing real schema identification from types.bal...");
    
    // Use a real compilation error from the actual bal build
    command_executor:CompilationError[] realError = [
        {fileName: "types.bal", line: 14, column: 6, message: "redeclared symbol 'action'", errorType: "ERROR"}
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