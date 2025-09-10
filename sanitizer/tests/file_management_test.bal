import sanitizer.file_management;

import ballerina/file;
import ballerina/io;
import ballerina/test;

@test:Config {}
function testBackupSpecFile() returns error? {
    string testContent = string `{
    "openapi": "3.0.1",
    "info": {
        "title": "Test API",
        "version": "1.0"
    }
}`;

    // Use a unique workspace for this test
    string workspace = "test_workspace_backup";

    // Create test workspace directory
    check file:createDir(workspace, file:RECURSIVE);

    // Create test file
    string testFile = workspace + "/openapi.json";
    check io:fileWriteString(testFile, testContent);

    // Test backup
    string|error result = file_management:backupSpec(testFile);
    test:assertTrue(result is string);

    if (result is string) {
        test:assertTrue(check file:test(result, file:EXISTS));
        string backupContent = check io:fileReadString(result);
        test:assertEquals(backupContent, testContent);

        // Cleanup backup file
        _ = check file:remove(result);
    }

    // Cleanup original file
    _ = check file:remove(testFile);

    // Cleanup directory
    _ = check file:remove(workspace);
}

@test:Config {}
function testCopySpecFile() returns error? {
    string testContent = string `{
    "openapi": "3.0.1",
    "info": {
        "title": "Test API Copy",
        "version": "1.0"
    }
}`;

    string sourceFile = "test_workspace/source.json";
    string targetFile = "test_workspace/target.json";

    // Create source file
    check io:fileWriteString(sourceFile, testContent);

    // Test copy
    error? result = file_management:copySpecFile(sourceFile, targetFile);
    test:assertTrue(result is ());

    // Verify copy
    test:assertTrue(check file:test(targetFile, file:EXISTS));
    string copiedContent = check io:fileReadString(targetFile);
    test:assertEquals(copiedContent, testContent);

    // Cleanup
    check file:remove(sourceFile);
    check file:remove(targetFile);
}

@test:Config {}
function testRenameSpecFiles() returns error? {
    string originalContent = string `{"openapi": "3.0.1", "info": {"title": "Original", "version": "1.0"}}`;
    string alignedContent = string `{"openapi": "3.0.1", "info": {"title": "Aligned", "version": "1.0"}}`;

    string originalFile = "test_workspace/openapi.json";
    string alignedFile = "test_workspace/aligned_ballerina_openapi.json";

    // Create test files
    check io:fileWriteString(originalFile, originalContent);
    check io:fileWriteString(alignedFile, alignedContent);

    // Test rename operation
    file_management:RenameResult|error result = file_management:renameSpecFiles(
            "test_workspace",
            originalFile,
            alignedFile
    );

    test:assertTrue(result is file_management:RenameResult);

    if (result is file_management:RenameResult) {
        // Verify original is renamed to original_openapi.json
        test:assertTrue(check file:test(result.originalBackupPath, file:EXISTS));
        string backupContent = check io:fileReadString(result.originalBackupPath);
        test:assertEquals(backupContent, originalContent);

        // Verify aligned is renamed to openapi.json
        test:assertTrue(check file:test(result.newSpecPath, file:EXISTS));
        string newContent = check io:fileReadString(result.newSpecPath);
        test:assertEquals(newContent, alignedContent);

        // Cleanup
        check file:remove(result.originalBackupPath);
        check file:remove(result.newSpecPath);
    }
}

@test:Config {}
function testCreateWorkingDirectory() returns error? {
    string workspacePath = "test_workspace/temp_work";

    // Test directory creation
    error? result = file_management:createWorkingDirectory(workspacePath);
    test:assertTrue(result is ());

    // Verify directory exists
    test:assertTrue(check file:test(workspacePath, file:EXISTS));

    // Cleanup
    check file:remove(workspacePath);
}

@test:Config {}
function testCleanupWorkspace() returns error? {
    string workspacePath = "test_workspace/cleanup_test";
    string testFile = workspacePath + "/test.json";

    // Create workspace and file
    check file:createDir(workspacePath, file:RECURSIVE);
    check io:fileWriteString(testFile, "{}");

    // Test cleanup
    error? result = file_management:cleanupWorkspace(workspacePath, ["test.json"]);
    test:assertTrue(result is ());

    // Verify file is removed but directory exists
    test:assertFalse(check file:test(testFile, file:EXISTS));
    test:assertTrue(check file:test(workspacePath, file:EXISTS));

    // Cleanup
    check file:remove(workspacePath);
}
