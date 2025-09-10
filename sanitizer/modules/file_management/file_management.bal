import ballerina/file;
import ballerina/io;
import ballerina/time;

public type FileManagementError distinct error;

public type RenameResult record {|
    string originalBackupPath;
    string newSpecPath;
|};

public type WorkspaceConfig record {|
    string workspacePath;
    string originalSpec;
    string workingSpec;
    string[] tempFiles;
|};

# Backup the original OpenAPI spec file with timestamp
#
# + specPath - Path to the OpenAPI spec file to backup
# + return - Path to the backup file or error
public function backupSpec(string specPath) returns string|FileManagementError {
    boolean|error exists = file:test(specPath, file:EXISTS);
    if (exists is error || !exists) {
        return error FileManagementError("Source spec file does not exist: " + specPath);
    }

    // Generate timestamped backup filename
    time:Utc currentTime = time:utcNow();
    string timestamp = currentTime[0].toString();
    string backupPath = specPath + ".backup." + timestamp;

    error? result = copySpecFile(specPath, backupPath);
    if (result is error) {
        return error FileManagementError("Failed to create backup", result);
    }

    return backupPath;
}

# Copy spec file from source to target
#
# + sourcePath - Source file path
# + targetPath - Target file path  
# + return - Error if copy fails
public function copySpecFile(string sourcePath, string targetPath) returns error? {
    boolean|error sourceExists = file:test(sourcePath, file:EXISTS);
    if (sourceExists is error || !sourceExists) {
        return error FileManagementError("Source file does not exist: " + sourcePath);
    }

    // Ensure target directory exists
    string targetDir = getDirectoryPath(targetPath);
    if (targetDir != "") {
        boolean|error dirExists = file:test(targetDir, file:EXISTS);
        if (dirExists is error || !dirExists) {
            check file:createDir(targetDir, file:RECURSIVE);
        }
    }

    // Copy file content
    string content = check io:fileReadString(sourcePath);
    check io:fileWriteString(targetPath, content);
}

# Rename spec files: original -> original_openapi.json, aligned -> openapi.json
#
# + workspacePath - Workspace directory path
# + originalPath - Current original spec file path
# + alignedPath - Current aligned spec file path
# + return - RenameResult with new paths or error
public function renameSpecFiles(string workspacePath, string originalPath, string alignedPath) returns RenameResult|FileManagementError {
    boolean|error originalExists = file:test(originalPath, file:EXISTS);
    if (originalExists is error || !originalExists) {
        return error FileManagementError("Original spec file not found: " + originalPath);
    }

    boolean|error alignedExists = file:test(alignedPath, file:EXISTS);
    if (alignedExists is error || !alignedExists) {
        return error FileManagementError("Aligned spec file not found: " + alignedPath);
    }

    string originalBackupPath = workspacePath + "/original_openapi.json";
    string newSpecPath = workspacePath + "/openapi.json";

    // Copy original to backup location
    error? copyOriginalResult = copySpecFile(originalPath, originalBackupPath);
    if (copyOriginalResult is error) {
        return error FileManagementError("Failed to backup original spec", copyOriginalResult);
    }

    // Copy aligned to new location
    error? copyAlignedResult = copySpecFile(alignedPath, newSpecPath);
    if (copyAlignedResult is error) {
        return error FileManagementError("Failed to copy aligned spec", copyAlignedResult);
    }

    return {
        originalBackupPath: originalBackupPath,
        newSpecPath: newSpecPath
    };
}

# Create working directory for processing
#
# + workspacePath - Path to working directory
# + return - Error if creation fails
public function createWorkingDirectory(string workspacePath) returns error? {
    boolean|error workspaceExists = file:test(workspacePath, file:EXISTS);
    if (workspaceExists is error || !workspaceExists) {
        check file:createDir(workspacePath, file:RECURSIVE);
    }
}

# Clean up temporary files in workspace
#
# + workspacePath - Workspace directory path
# + filesToRemove - List of files to remove
# + return - Error if cleanup fails
public function cleanupWorkspace(string workspacePath, string[] filesToRemove) returns error? {
    foreach string fileName in filesToRemove {
        string filePath = workspacePath + "/" + fileName;
        boolean|error fileExists = file:test(filePath, file:EXISTS);
        if (!(fileExists is error) && fileExists) {
            check file:remove(filePath);
        }
    }
}

# Get workspace configuration for spec processing
#
# + inputSpecPath - Input OpenAPI spec file path
# + workspacePath - Working directory path (optional, defaults to temp-workspace)
# + return - WorkspaceConfig with paths or error
public function createWorkspaceConfig(string inputSpecPath, string workspacePath = "temp-workspace") returns WorkspaceConfig|FileManagementError {
    boolean|error inputExists = file:test(inputSpecPath, file:EXISTS);
    if (inputExists is error || !inputExists) {
        return error FileManagementError("Input spec file not found: " + inputSpecPath);
    }

    // Ensure workspace exists
    error? createResult = createWorkingDirectory(workspacePath);
    if (createResult is error) {
        return error FileManagementError("Failed to create workspace", createResult);
    }

    // Copy input to workspace as working copy
    string workingSpec = workspacePath + "/working_openapi.json";
    error? copyResult = copySpecFile(inputSpecPath, workingSpec);
    if (copyResult is error) {
        return error FileManagementError("Failed to create working copy", copyResult);
    }

    return {
        workspacePath: workspacePath,
        originalSpec: inputSpecPath,
        workingSpec: workingSpec,
        tempFiles: ["flattened_openapi.json", "aligned_ballerina_openapi.json"]
    };
}

# Helper function to extract directory path from file path
#
# + filePath - Full file path
# + return - Directory path or empty string if no directory
function getDirectoryPath(string filePath) returns string {
    int? lastSlashIndex = filePath.lastIndexOf("/");
    if (lastSlashIndex is int) {
        return filePath.substring(0, lastSlashIndex);
    }
    return "";
}

# Validate that required files exist for processing
#
# + config - Workspace configuration
# + return - true if valid, error otherwise
public function validateWorkspace(WorkspaceConfig config) returns boolean|FileManagementError {
    boolean|error workspaceExists = file:test(config.workspacePath, file:EXISTS);
    if (workspaceExists is error || !workspaceExists) {
        return error FileManagementError("Workspace directory not found: " + config.workspacePath);
    }

    boolean|error workingSpecExists = file:test(config.workingSpec, file:EXISTS);
    if (workingSpecExists is error || !workingSpecExists) {
        return error FileManagementError("Working spec file not found: " + config.workingSpec);
    }

    return true;
}
