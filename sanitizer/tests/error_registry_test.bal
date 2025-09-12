import sanitizer.command_executor;
import sanitizer.error_registry;

import ballerina/file;
import ballerina/io;
import ballerina/test;

@test:Config {}
function testMatchErrorPattern() returns error? {
    // Test redeclared symbol pattern matching
    command_executor:CompilationError redeclaredError = {
        fileName: "types.bal",
        line: 14,
        column: 6,
        message: "redeclared symbol 'token'",
        errorType: "ERROR"
    };

    error_registry:ErrorPattern? pattern = error_registry:matchErrorPattern(redeclaredError);
    test:assertTrue(pattern is error_registry:ErrorPattern);

    if (pattern is error_registry:ErrorPattern) {
        test:assertEquals(pattern.patternId, "REDECLARED_SYMBOL");
        test:assertEquals(pattern.category, "NAMING_CONFLICT");
        test:assertTrue(pattern.message.includes("redeclared symbol"));
    }
}

@test:Config {}
function testMatchMissingHashTokenPattern() returns error? {
    command_executor:CompilationError missingHashError = {
        fileName: "client.bal",
        line: 19,
        column: 7,
        message: "missing hash token",
        errorType: "ERROR"
    };

    error_registry:ErrorPattern? pattern = error_registry:matchErrorPattern(missingHashError);
    test:assertTrue(pattern is error_registry:ErrorPattern);

    if (pattern is error_registry:ErrorPattern) {
        test:assertEquals(pattern.patternId, "MISSING_HASH_TOKEN");
        test:assertEquals(pattern.category, "SYNTAX_ERROR");
    }
}

@test:Config {}
function testUnknownErrorPattern() returns error? {
    command_executor:CompilationError unknownError = {
        fileName: "unknown.bal",
        line: 1,
        column: 1,
        message: "some completely unknown error",
        errorType: "ERROR"
    };

    error_registry:ErrorPattern? pattern = error_registry:matchErrorPattern(unknownError);
    test:assertTrue(pattern is ());
}

@test:Config {}
function testApplyRedeclaredSymbolFix() returns error? {
    // Create test OpenAPI spec with redeclared symbol issue
    string testSpec = string `{
    "openapi": "3.0.1",
    "info": {"title": "Test", "version": "1.0"},
    "components": {
        "schemas": {
            "Event": {
                "type": "object",
                "properties": {
                    "action": {"type": "string"},
                    "additionalDetails": {"type": "string"},
                    "objectType": {"type": "string"}
                }
            },
            "DiscussionCreateAllOf2": {
                "type": "object",
                "properties": {
                    "action": {"type": "string"},
                    "additionalDetails": {"type": "string"},
                    "objectType": {"type": "string"},
                    "uniqueProperty": {"type": "string"}
                }
            },
            "TestComposite": {
                "allOf": [
                    {"$ref": "#/components/schemas/Event"},
                    {"$ref": "#/components/schemas/DiscussionCreateAllOf2"}
                ]
            }
        }
    }
}`;

    // Create workspace and spec file
    string workspace = "test_workspace_fix";
    check file:createDir(workspace, file:RECURSIVE);
    string specFile = workspace + "/test_spec.json";
    check io:fileWriteString(specFile, testSpec);

    // Create error pattern
    error_registry:ErrorPattern pattern = {
        patternId: "REDECLARED_SYMBOL",
        category: "NAMING_CONFLICT",
        message: "redeclared symbol 'token'",
        description: "Multiple properties with same name cause conflicts",
        fixStrategy: "REMOVE_CONFLICTING_PROPERTY",
        handlingStrategy: "PROGRAMMATIC_SPEC_FIX"
    };

    // Apply fix (now expects schema name instead of property name)
    error_registry:FixResult result = check error_registry:applyFix(pattern, "DiscussionCreateAllOf2", specFile);

    test:assertTrue(result.success);
    test:assertTrue(result.changesApplied >= 1); // Should inline schema and remove definition

    // Verify the fix was applied - the conflicting schema should be removed and inlined
    string fixedSpec = check io:fileReadString(specFile);
    test:assertFalse(fixedSpec.includes("\"DiscussionCreateAllOf2\""), "Schema name should be removed from definitions");
    test:assertTrue(fixedSpec.includes("\"uniqueProperty\""), "Unique property should be preserved in inlined schema");

    // Cleanup
    _ = check file:remove(specFile);
    _ = check file:remove(workspace);
}

@test:Config {}
function testApplyMissingHashTokenFix() returns error? {
    string testSpec = string `{
    "openapi": "3.0.1",
    "info": {"title": "Test", "version": "1.0"},
    "components": {
        "schemas": {
            "TestRecord": {
                "type": "object",
                "properties": {
                    "data": {"type": "string"}
                }
            }
        }
    }
}`;

    string workspace = "test_workspace_hash";
    check file:createDir(workspace, file:RECURSIVE);
    string specFile = workspace + "/hash_spec.json";
    check io:fileWriteString(specFile, testSpec);

    error_registry:ErrorPattern pattern = {
        patternId: "MISSING_HASH_TOKEN",
        category: "SYNTAX_ERROR",
        message: "missing hash token",
        description: "Record types need proper field definitions",
        fixStrategy: "ADD_REQUIRED_FIELDS",
        handlingStrategy: "UNSUPPORTED"
    };

    error_registry:FixResult result = check error_registry:applyFix(pattern, "TestRecord", specFile);

    test:assertTrue(result.success);
    test:assertTrue(result.changesApplied >= 1);

    // Cleanup
    _ = check file:remove(specFile);
    _ = check file:remove(workspace);
}

@test:Config {}
function testBatchFixApplication() returns error? {
    // Create multiple compilation errors of the same type
    command_executor:CompilationError[] errors = [
        {fileName: "types.bal", line: 14, column: 6, message: "redeclared symbol 'token'", errorType: "ERROR"},
        {fileName: "types.bal", line: 25, column: 8, message: "redeclared symbol 'token'", errorType: "ERROR"},
        {fileName: "types.bal", line: 45, column: 10, message: "redeclared symbol 'token'", errorType: "ERROR"}
    ];

    string workspace = "test_workspace_batch";
    check file:createDir(workspace, file:RECURSIVE);
    string specFile = workspace + "/batch_spec.json";

    string testSpec = string `{
    "openapi": "3.0.1",
    "info": {"title": "Test", "version": "1.0"},
    "components": {
        "schemas": {
            "Event": {
                "type": "object",
                "properties": {
                    "action": {"type": "string"},
                    "additionalDetails": {"type": "string"},
                    "objectType": {"type": "string"}
                }
            },
            "token": {
                "type": "object",
                "properties": {
                    "action": {"type": "string"},
                    "additionalDetails": {"type": "string"},
                    "objectType": {"type": "string"},
                    "tokenValue": {"type": "string"}
                }
            },
            "TestComposite": {
                "allOf": [
                    {"$ref": "#/components/schemas/Event"},
                    {"$ref": "#/components/schemas/token"}
                ]
            }
        }
    }
}`;

    check io:fileWriteString(specFile, testSpec);

    // Apply batch fix
    error_registry:BatchFixResult batchResult = check error_registry:applyBatchFixes(errors, specFile);

    test:assertEquals(batchResult.totalErrors, 3);
    test:assertEquals(batchResult.fixedErrors, 1); // One fix applied for the "token" schema
    test:assertEquals(batchResult.failedErrors, 0);

    // Cleanup
    _ = check file:remove(specFile);
    _ = check file:remove(workspace);
}

@test:Config {}
function testGetAvailablePatterns() returns error? {
    error_registry:ErrorPattern[] patterns = error_registry:getAvailablePatterns();

    test:assertTrue(patterns.length() >= 2);

    // Check that we have the basic patterns
    boolean hasRedeclaredSymbol = false;
    boolean hasMissingHashToken = false;

    foreach error_registry:ErrorPattern pattern in patterns {
        if (pattern.patternId == "REDECLARED_SYMBOL") {
            hasRedeclaredSymbol = true;
        }
        if (pattern.patternId == "MISSING_HASH_TOKEN") {
            hasMissingHashToken = true;
        }
    }

    test:assertTrue(hasRedeclaredSymbol);
    test:assertTrue(hasMissingHashToken);
}
