
enum ThemeMode {
	Dark
	Light
}

function theme_mode {
	#[OutputType([ThemeMode])]
	param ()

	[Console]::Write("`e[?996n")
	start-sleep -Milliseconds 15
	$buf = [System.Collections.Generic.List[Char]]::new(9)
	while ([Console]::KeyAvailable) {
		[System.ConsoleKeyInfo]$key = [Console]::ReadKey($false)
		[Char]$key_char = $key.KeyChar
		$buf.Add($key_char)
	}

	[string]$output = ""
	for ($i = 0; $i -lt $buf.Count; $i++) {
		$output += "{0:X2} " -f $buf[$i]
	}

	return $output
}
