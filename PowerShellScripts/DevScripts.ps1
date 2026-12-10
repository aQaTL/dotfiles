function pr_review_start_reset_to_merge_base {
	param (
		[Parameter(ValueFromPipeline = $true)]
		[string]$MergeBase = "master"
	)

	Set-StrictMode -Version 3.0
	$ErrorActionPreference = "Stop"
	$PSNativeCommandUseErrorActionPreference = $true

	$merge_base_commit_hash = ex "git merge-base HEAD ${MergeBase}"
	[void](ex "git reset --soft $merge_base_commit_hash")

	return $null
}

function pr_review_end_reset_back_to_origin {
	Set-StrictMode -Version 3.0
	$ErrorActionPreference = "Stop"
	$PSNativeCommandUseErrorActionPreference = $true

	$current_branch = ex "git branch --show-current"
	[void](ex "git reset --hard origin/$current_branch")

	return $null
}

function pr_worktree { 
	param (
		[Parameter(
			Mandatory = $true,
			ValueFromPipeline = $true
		)]
		[string]$branch_name,

		[switch]$open
	)

	Set-StrictMode -Version 3.0
	$ErrorActionPreference = "Stop"
	$PSNativeCommandUseErrorActionPreference = $true

	$branch_name = $branch_name.Trim()

	$repo_path = git rev-parse --show-toplevel
	$repo_filename = Split-Path -Leaf $repo_path
	$worktree_name = "${repo_filename}_$($branch_name -replace "/|_", "-")"
	$worktree_path = Join-Path (Split-Path -Parent $repo_path) $worktree_name
	Write-Host "git worktree add $worktree_path $branch_name" -ForegroundColor Magenta
	git worktree add -- $worktree_path $branch_name

	if (-not $open) {
		return
	}

	[void](kitten '@' launch --type=tab --cwd $worktree_path)
}

function pr_worktree_remove { 
	param (
		[switch]$force
	)

	Set-StrictMode -Version 3.0
	$ErrorActionPreference = "Stop"
	$PSNativeCommandUseErrorActionPreference = $true

	$paths = ex "git rev-parse --show-toplevel --git-common-dir"
	$repo_path = $paths[0]
	$original_repo_path = $paths[1]

	ex "Set-Location $original_repo_path"

	$force_arg = $force ? "--force" : "" 
	ex "git worktree remove $repo_path $force_arg"

	ex "Set-Location .."
}

function git_checkout_fuzzy_search {
	Set-StrictMode -Version 3.0

	[string[]]$branches = git branch --format='%(refname:short)'
	if (-not $?) {
		return
	}
	[string]$branch_name = $branches | fzf
	if (-not $?) {
		return
	}
	ex git checkout $branch_name 
}

Set-Alias -Name gco -Scope Script -Value git_checkout_fuzzy_search 

function print_cmd_and_execute {
	[string]$cmd = $Args -join " "
	Write-Host $cmd -ForegroundColor Magenta
	[string[]]$cmd_output = Invoke-Expression $cmd | Out-String -Stream
	if (${cmd_output}?.Count -ne 0 -and -not [string]::IsNullOrWhiteSpace(${cmd_output}?[0])) {
		Write-Host ($cmd_output -join "`n")
	}
	return $cmd_output
}

Set-Alias -Name ex -Scope Script -Value print_cmd_and_execute

function print_script_block_and_execute {
	param(
		[Parameter(Mandatory = $true)]
		[scriptblock]$script
	)

	Write-Host "${script}".Trim() -ForegroundColor Magenta
	$cmd_output = & $script
	if ($null -ne $cmd_output) {
		Write-Host $cmd_output
	}
	return $cmd_output
}

Set-Alias -Name sb_ex -Scope Script -Value print_script_block_and_execute
