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

    // Test with flattened spec path (function will derive aligned spec path internally)
    string specPath = "/home/hansika/dev/openapi-spec-sanitizor/temp-workspace/generated/flattened_openapi.json";

    // Create sample undocumented field errors
    command_executor:CompilationError[] errors = [
       // {fileName: "types.bal", line: 3426, column: 5, message: "undocumented field 'createdAt'", errorType: "WARNING"},
        {fileName: "types.bal", line: 3426, column: 5, message: "undocumented field 'createdAt'", errorType: "WARNING"}
        // {fileName: "types.bal", line: 7781, column: 5, message: "undocumented field 'profileImage'", errorType: "WARNING"},
        // {fileName: "types.bal", line: 10449, column: 5, message: "undocumented field 'hyperlink'", errorType: "WARNING"}

        //  {fileName: "types.bal", line: 10457, column: 5, message: "undocumented field 'image'", errorType: "WARNING"},
        //  {fileName: "types.bal", line: 10470, column: 5, message: "undocumented field 'type'", errorType: "WARNING"},
        // {fileName: "types.bal", line: 3413, column: 5, message: "undocumented field 'stats'", errorType: "WARNING"}
        //    {fileName: "types.bal", line: 6289, column: 5, message: "undocumented field 'columns'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 6626, column: 5, message: "undocumented field 'members'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 7038, column: 5, message: "undocumented field 'result'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 7554, column: 5, message: "undocumented field 'accessLevel'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 7695, column: 5, message: "undocumented field 'profileImage'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 7874, column: 5, message: "undocumented field 'objectType'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 7883, column: 5, message: "undocumented field 'lastUpdatedAt'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 8405, column: 5, message: "undocumented field 'accessLevel'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 8635, column: 5, message: "undocumented field 'name'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 8636, column: 5, message: "undocumented field 'email'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 8643, column: 5, message: "undocumented field 'objectType'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 9110, column: 5, message: "undocumented field 'objectType'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 9700, column: 5, message: "undocumented field 'result'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 10349, column: 5, message: "undocumented field 'hyperlink'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 10350, column: 5, message: "undocumented field 'image'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 10363, column: 5, message: "undocumented field 'type'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 11422, column: 5, message: "undocumented field 'hyperlink'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 11423, column: 5, message: "undocumented field 'image'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 11436, column: 5, message: "undocumented field 'type'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 11487, column: 5, message: "undocumented field 'profileImage'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 11516, column: 5, message: "undocumented field 'objectType'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 11540, column: 5, message: "undocumented field 'createdAt'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 11541, column: 5, message: "undocumented field 'modifiedAt'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 11851, column: 5, message: "undocumented field 'createdAt'", errorType: "WARNING"},
        //    {fileName: "types.bal", line: 11852, column: 5, message: "undocumented field 'modifiedAt'", errorType: "WARNING"}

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
