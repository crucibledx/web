# Installs ember on Windows from its GitHub releases:
#
#   irm https://crucibledx.dev/ember/install.ps1 | iex
#
# EMBER_VERSION pins a release, such as 0.1.0 (default: the latest published one). EMBER_INSTALL_DIR is where
# ember.exe goes (default: %LOCALAPPDATA%\Programs\ember); the script adds it to your user PATH. EMBER_RELEASES_URL
# replaces https://github.com/crucibledx/ember/releases with a server of the same layout, such as a mirror or
# install/test.ps1's fake one.
#
# Runs in Windows PowerShell 5.1 and PowerShell 7 and needs no administrator rights. The zip's SHA-256 must match the
# release's checksums.txt, or nothing is installed. It runs `ember setup --dry-run`, which changes nothing; harness
# settings change only when you run `ember setup` yourself.
#
# Everything runs inside one script block. Through iex a failure throws rather than calling exit, which would close the
# window; powershell -Command "irm ... | iex" still exits 1.

& {
    function Install-Ember {
        $ErrorActionPreference = 'Stop'
        # Invoke-WebRequest's progress bar makes Windows PowerShell 5.1 download many times slower.
        $ProgressPreference = 'SilentlyContinue'
        # Windows PowerShell 5.1 can default to TLS 1.0, which GitHub refuses.
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor
            [Net.SecurityProtocolType]::Tls12

        if (-not ($PSVersionTable.PSEdition -eq 'Desktop' -or $IsWindows)) {
            throw 'install.ps1 is for Windows; on macOS or Linux run: curl -fsSL https://crucibledx.dev/ember/install.sh | sh'
        }
        $arch = Get-EmberArch
        $releases = 'https://github.com/crucibledx/ember/releases'
        if ($env:EMBER_RELEASES_URL) { $releases = $env:EMBER_RELEASES_URL.TrimEnd('/') }
        $dir = Get-EmberInstallDir
        $version = Get-EmberVersion $releases
        $archive = "ember_${version}_windows_$arch.zip"

        $tmp = Join-Path ([IO.Path]::GetTempPath()) ('ember-install-' + [Guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $tmp | Out-Null
        try {
            Write-Host "Downloading ember $version for windows/$arch"
            $sums = Join-Path $tmp 'checksums.txt'
            $zip = Join-Path $tmp $archive
            Get-EmberFile "$releases/download/v$version/checksums.txt" $sums "checksums.txt of release $version"
            Get-EmberFile "$releases/download/v$version/$archive" $zip "$archive of release $version"
            Test-EmberChecksum $sums $zip $archive $version
            Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $tmp 'archive')
            $binary = Join-Path $tmp 'archive\bin\ember.exe'
            if (-not (Test-Path -LiteralPath $binary -PathType Leaf)) {
                throw "$archive has no bin/ember.exe; nothing was installed"
            }
            $target = Install-EmberBinary $binary $dir
        } finally {
            Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
        }
        Write-Host "Installed $target"
        $code = Invoke-EmberNative $target @('version')
        if ($code -ne 0) { throw "installed $target, but it does not run on this machine (exit $code)" }

        if (Add-EmberUserPath $dir) {
            Write-Host ''
            Write-Host "Added $dir to your user PATH. Open a new terminal to run ember from anywhere."
        }
        $ember = "& '$($target.Replace("'", "''"))'"
        if (Test-EmberPathEntry $env:Path $dir) {
            $ember = 'ember'
        } else {
            $env:Path = "$env:Path;$dir"
        }

        Write-Host ''
        Write-Host 'ember setup --dry-run (shows what setup would change, and changes nothing):'
        $code = Invoke-EmberNative $target @('setup', '--dry-run')
        if ($code -ne 0) { Write-Host "ember setup --dry-run exited $code; its output above says why." }
        Write-Host ''
        Write-Host 'Next, point your coding agents at Ember. Windows has no local stack, so setup needs --endpoint:'
        Write-Host "  $ember setup --endpoint <your OTLP/HTTP URL>"
    }

    # The directory goes into the user PATH for good, so it must not depend on the current directory, and ; would
    # split it into two entries.
    function Get-EmberInstallDir {
        $dir = $env:EMBER_INSTALL_DIR
        if (-not $dir) {
            if (-not $env:LOCALAPPDATA) { throw 'LOCALAPPDATA is not set; set EMBER_INSTALL_DIR to where ember.exe should go' }
            $dir = Join-Path $env:LOCALAPPDATA 'Programs\ember'
        }
        $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($dir)
        if (-not [IO.Path]::IsPathRooted($full) -or $full.Contains(';')) {
            throw "EMBER_INSTALL_DIR must be a directory path without ';', got '$dir'"
        }
        return $full
    }

    function Get-EmberArch {
        $arch = $env:PROCESSOR_ARCHITECTURE
        # 32-bit PowerShell on 64-bit Windows reports x86 and the machine in PROCESSOR_ARCHITEW6432.
        if ($arch -eq 'x86' -and $env:PROCESSOR_ARCHITEW6432) { $arch = $env:PROCESSOR_ARCHITEW6432 }
        switch ($arch) {
            'AMD64' { return 'amd64' }
            'ARM64' {
                Write-Host 'Windows on Arm: installing the amd64 build, which runs under x64 emulation.'
                return 'amd64'
            }
        }
        throw "no ember release for $arch Windows; releases are for 64-bit Windows (amd64)"
    }

    # GitHub redirects /latest to /tag/v<version> of the latest published release, or to the releases page when there
    # is none yet (prereleases do not count).
    function Get-EmberVersion([string]$releases) {
        if ($env:EMBER_VERSION) {
            $version = $env:EMBER_VERSION -creplace '^v', ''
        } else {
            try {
                $latest = Invoke-EmberRetry "$releases/latest" {
                    $response = [Net.WebRequest]::Create("$releases/latest").GetResponse()
                    $response.ResponseUri.AbsoluteUri
                    $response.Close()
                }
            } catch {
                throw "cannot reach $releases/latest: $($_.Exception.Message)"
            }
            if ($latest -notmatch '/tag/v([^/]+)$') {
                throw "no published release at $releases yet; set EMBER_VERSION to a version listed there"
            }
            $version = $Matches[1]
        }
        if ($version -cnotmatch '^[0-9A-Za-z.+-]+$') {
            throw "EMBER_VERSION must be a release version such as 0.1.0, got '$version'"
        }
        return $version
    }

    function Get-EmberFile([string]$url, [string]$path, [string]$what) {
        try {
            Invoke-EmberRetry $what { Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $path }
        } catch {
            throw "cannot download $what from $url ($($_.Exception.Message))"
        }
    }

    # Runs $action again after a transient error, up to three more times, 1, 2 and 4 seconds apart: the schedule of
    # install.sh's curl --retry 3. Windows PowerShell 5.1's Invoke-WebRequest has no -MaximumRetryCount.
    function Invoke-EmberRetry([string]$what, [scriptblock]$action) {
        $delay = 1
        for ($try = 1; ; $try++) {
            try {
                return & $action
            } catch {
                $transient = Test-EmberTransient $_.Exception
                # A WebException's response holds one of the two connections .NET Framework allows per host until it
                # is closed, and closed, it no longer has a status code.
                for ($e = $_.Exception; $e; $e = $e.InnerException) {
                    if ($e -is [Net.WebException] -and $e.Response) { $e.Response.Close() }
                }
                if ($try -gt 3 -or -not $transient) { throw }
                Write-Host "Could not get $what ($($_.Exception.Message)); retrying in $delay s"
                Start-Sleep -Seconds $delay
                $delay *= 2
            }
        }
    }

    # Transient: no connection, a timeout, a dropped connection, or a 408, 429 or 5xx response. A 404 is not, nor a
    # failed TLS handshake .NET recognizes as one. Windows PowerShell 5.1 raises WebException; PowerShell 7 raises
    # HttpResponseException for a response and HttpRequestException around a SocketException or IOException otherwise,
    # or TaskCanceledException on a timeout. Each may come wrapped, as when a .NET method throws inside a script block,
    # and PowerShell 7's WebRequest wraps the HttpRequestException in a WebException with status UnknownError. An
    # IOException counts only from the HTTP stack: an HttpIOException, or one inside an HttpRequestException or
    # WebException. Any other is -OutFile failing to write, such as on a full disk, which PowerShell 7 wraps in an
    # AggregateException. Types are compared by name: Windows PowerShell 5.1 may not have loaded System.Net.Http.
    function Test-EmberTransient([Exception]$exception) {
        for ($e = $exception; $e; $e = $e.InnerException) {
            if ($e -is [Security.Authentication.AuthenticationException]) { return $false }
        }
        $parent = ''
        for ($e = $exception; $e; $e = $e.InnerException) {
            $type = $e.GetType().FullName
            if ($e.PSObject.Properties['Response'] -and $e.Response) {
                $code = [int]$e.Response.StatusCode
                return $code -eq 408 -or $code -eq 429 -or $code -ge 500
            }
            if ($e -is [Net.WebException] -and "$($e.Status)" -in @('ConnectFailure', 'NameResolutionFailure', 'Timeout',
                    'ConnectionClosed', 'ReceiveFailure', 'SendFailure', 'KeepAliveFailure', 'PipelineFailure')) {
                return $true
            }
            if ($e -is [Net.Sockets.SocketException] -or $e -is [TimeoutException] -or
                $e -is [Threading.Tasks.TaskCanceledException]) { return $true }
            if ($e -is [IO.IOException] -and ($type -eq 'System.Net.Http.HttpIOException' -or
                    $parent -in @('System.Net.Http.HttpRequestException', 'System.Net.WebException'))) { return $true }
            $parent = $type
        }
        return $false
    }

    function Test-EmberChecksum([string]$sums, [string]$zip, [string]$archive, [string]$version) {
        $expected = $null
        foreach ($line in Get-Content -LiteralPath $sums) {
            $fields = -split $line
            if ($fields.Count -ge 2 -and ($fields[1] -eq $archive -or $fields[1] -eq "*$archive")) {
                $expected = $fields[0].ToLowerInvariant()
                break
            }
        }
        if (-not $expected) { throw "checksums.txt of release $version does not list $archive; nothing was installed" }
        $actual = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actual -ne $expected) {
            throw "checksum mismatch for ${archive}: checksums.txt has $expected, the download has $actual; nothing was installed"
        }
    }

    # Windows cannot overwrite a running ember.exe but can rename it, so the old one moves aside first, under a name
    # of its own: one set aside by an earlier upgrade may still run. A failed install puts it back.
    function Install-EmberBinary([string]$binary, [string]$dir) {
        try {
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            # Windows PowerShell 5.1 returns without an error when a file is in the way.
            if (-not (Test-Path -LiteralPath $dir -PathType Container)) { throw "$dir is not a directory" }
        } catch {
            throw "cannot create $dir; set EMBER_INSTALL_DIR to a directory you can write ($($_.Exception.Message))"
        }
        $target = Join-Path $dir 'ember.exe'
        $staged = Join-Path $dir ".ember.install.$PID.exe"
        $old = Join-Path $dir ".ember.old.$([Guid]::NewGuid().ToString('N')).exe"
        Get-ChildItem -LiteralPath $dir -Filter '.ember.old.*.exe' -Force |
            Remove-Item -Force -ErrorAction SilentlyContinue
        try {
            Copy-Item -LiteralPath $binary -Destination $staged
            if (Test-Path -LiteralPath $target) {
                Move-Item -LiteralPath $target -Destination $old
            }
            Move-Item -LiteralPath $staged -Destination $target
        } catch {
            if (-not (Test-Path -LiteralPath $target) -and (Test-Path -LiteralPath $old)) {
                Move-Item -LiteralPath $old -Destination $target
            }
            Remove-Item -LiteralPath $staged -Force -ErrorAction SilentlyContinue
            throw "cannot write ${target}; the installed ember, if any, is unchanged ($($_.Exception.Message))"
        }
        # Fails while the old ember still runs; the next install removes it.
        Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
        return $target
    }

    # A relative entry such as bin matches only in its current directory, so it never counts.
    function Test-EmberPathEntry([string]$path, [string]$dir) {
        $want = [IO.Path]::GetFullPath($dir).TrimEnd('\')
        foreach ($entry in $path -split ';') {
            if (-not $entry) { continue }
            $expanded = [Environment]::ExpandEnvironmentVariables($entry)
            if ($expanded -notmatch '^([A-Za-z]:[\\/]|\\\\)') { continue }
            try { $expanded = [IO.Path]::GetFullPath($expanded) } catch { continue }
            if ($expanded.TrimEnd('\') -ieq $want) { return $true }
        }
        return $false
    }

    # Edits the registry value itself: [Environment]::SetEnvironmentVariable would store the user PATH as REG_SZ,
    # expanding entries such as %USERPROFILE%\bin for good.
    function Add-EmberUserPath([string]$dir) {
        $key = Get-Item -LiteralPath 'HKCU:\Environment'
        $raw = $key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
        if (Test-EmberPathEntry $raw $dir) { return $false }
        $kind = 'ExpandString'
        if ($raw) { $kind = $key.GetValueKind('Path') }
        $entries = @($raw -split ';' | Where-Object { $_ }) + $dir
        try {
            Set-ItemProperty -LiteralPath 'HKCU:\Environment' -Name Path -Value ($entries -join ';') -Type $kind
        } catch {
            throw "ember.exe is installed in $dir, but adding it to your user PATH failed; add it yourself ($($_.Exception.Message))"
        }
        Send-EmberSettingChange
        return $true
    }

    # Explorer, and so every terminal started from it, reads the user PATH again only after this broadcast.
    function Send-EmberSettingChange {
        try {
            if (-not ('Ember.Native' -as [type])) {
                Add-Type -Namespace Ember -Name Native -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, UIntPtr wParam, string lParam, uint flags,
    uint timeout, out UIntPtr result);
'@
            }
            $result = [UIntPtr]::Zero
            # HWND_BROADCAST, WM_SETTINGCHANGE, SMTO_ABORTIFHUNG, at most 5 seconds.
            $sent = [Ember.Native]::SendMessageTimeout([IntPtr]0xffff, 0x1a, [UIntPtr]::Zero, 'Environment', 2, 5000,
                [ref]$result)
            if ($sent -eq [IntPtr]::Zero) { throw 'SendMessageTimeout failed or timed out' }
        } catch {
            Write-Host 'Could not notify Windows of the PATH change; sign out and in if new terminals miss ember.'
        }
    }

    # Native output goes to the host, not into the function's result. Windows PowerShell 5.1 turns a native
    # command's stderr into errors, which must not stop the install.
    function Invoke-EmberNative([string]$exe, [string[]]$arguments) {
        $ErrorActionPreference = 'Continue'
        & $exe @arguments | Out-Host
        return $LASTEXITCODE
    }

    try {
        Install-Ember
    } catch {
        $message = "ember install: $($_.Exception.Message)"
        # Run as a file (powershell -File install.ps1), the exit code reports the failure.
        if ($PSCommandPath) {
            [Console]::Error.WriteLine($message)
            exit 1
        }
        throw $message
    }
}
