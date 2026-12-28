param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ScriptArgs
)

dart app_config/app_config.dart @ScriptArgs
