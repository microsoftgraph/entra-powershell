# ------------------------------------------------------------------------------
#  Copyright (c) Microsoft Corporation.  All Rights Reserved.  Licensed under the MIT License.  See License in the project root for license information.
# ------------------------------------------------------------------------------
BeforeAll {
    if ((Get-Module -Name Microsoft.Entra.Beta.Reports) -eq $null) {
        Import-Module Microsoft.Entra.Beta.Reports      
    }
    Import-Module (Join-Path $PSScriptRoot "..\..\Common-Functions.ps1") -Force

    $scriptblock = {
        @{
            "isAdmin"                                       = "False"
            "isPasswordlessCapable"                         = "False"
            "isSystemPreferredAuthenticationMethodEnabled"  = "True"
            "id"                                            = "aaaaaaaa-2222-3333-4444-bbbbbbbbbbbb"
            "lastUpdatedDateTime"                           = "2021-07-01T00:00:00Z"
            "userPreferredMethodForSecondaryAuthentication" = "none"
            "isMfaRegistered"                               = "True"
            "isMfaCapable"                                  = "True"
            "isSsprRegistered"                              = "False"
            "userDisplayName"                               = "Sawyer Miller"
            "isSsprEnabled"                                 = "True"
            "userType"                                      = "member"
            "isSsprCapable"                                 = "True"
            "userPrincipalName"                             = "sawyermiller_gmail.com#EXT#@contoso.com"
        }
    }

    Mock -CommandName Invoke-MgGraphRequest -MockWith $scriptblock -ModuleName Microsoft.Entra.Beta.Reports
    Mock -CommandName Get-EntraContext -MockWith { @{Scopes = @("AuditLog.Read.All") } } -ModuleName Microsoft.Entra.Beta.Reports
}
Describe "Tests for Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport" {
    It "Should throw when not connected and not invoke SDK" {
        Mock -CommandName Get-EntraContext -MockWith { $null } -ModuleName Microsoft.Entra.Beta.Reports
        { Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -UserRegistrationDetailsId "aaaaaaaa-2222-3333-4444-bbbbbbbbbbbb" } | Should -Throw "Not connected to Microsoft Graph*"
        Should -Invoke -CommandName Invoke-MgGraphRequest -ModuleName Microsoft.Entra.Beta.Reports -Times 0
    }
    It "Result should not be empty" {
        $result = Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -UserRegistrationDetailsId "aaaaaaaa-2222-3333-4444-bbbbbbbbbbbb"
        $result | Should -Not -BeNullOrEmpty
        Should -Invoke -CommandName Invoke-MgGraphRequest -ModuleName Microsoft.Entra.Beta.Reports -Times 1
    }

    It "Should fail when UserRegistrationDetailsId is empty" {
        { Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -UserRegistrationDetailsId "" } | Should -Throw "Cannot bind argument to parameter 'UserRegistrationDetailsId'*"
    }
    It "Should fail when UserRegistrationDetailsId is null" {
        { Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -UserRegistrationDetailsId } | Should -Throw "Missing an argument for parameter 'UserRegistrationDetailsId'*"
    }    
    It "Should fail when All has an argument" {
        { Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -All $true } | Should -Throw "A positional parameter cannot be found that accepts argument 'True'.*"
    }
    It "Should fail when filter is empty" {
        { Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -Filter } | Should -Throw "Missing an argument for parameter 'Filter'*"
    }
    It "Should fail when Top is empty" {
        { Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -Top } | Should -Throw "Missing an argument for parameter 'Top'*"
    }
    It "Should fail when Top is invalid" {
        { Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -Top XY } | Should -Throw "Cannot process argument transformation on parameter 'Top'*"
    }         
    It "Should fail when invalid parameter is passed" {
        { Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -xyz } | Should -Throw "A parameter cannot be found that matches parameter name 'xyz'*"
    }
 
    It "Should contain 'User-Agent' header" {
        $userAgentHeaderValue = "PowerShell/$psVersion EntraPowershell/$entraVersion Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport"
        $result = Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -UserRegistrationDetailsId "aaaaaaaa-2222-3333-4444-bbbbbbbbbbbb"
        $result | Should -Not -BeNullOrEmpty
        Should -Invoke -CommandName Invoke-MgGraphRequest -ModuleName Microsoft.Entra.Beta.Reports -Times 1 -ParameterFilter {
            $Headers.'User-Agent' | Should -Be $userAgentHeaderValue
            $true
        }
    }
    It "Should return the results from every page when All is specified" {
        Mock -CommandName Invoke-MgGraphRequest -ModuleName Microsoft.Entra.Beta.Reports -MockWith {
            if ($Uri -like "*skiptoken*") {
                return @{ "value" = @(@{ "id" = "user-3" }) }
            }
            return @{
                "@odata.nextLink" = 'https://graph.microsoft.com/beta/reports/authenticationMethods/userRegistrationDetails?$skiptoken=page2'
                "value"           = @(@{ "id" = "user-1" }, @{ "id" = "user-2" })
            }
        }

        $result = Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -All
        $result | Should -HaveCount 3
        Should -Invoke -CommandName Invoke-MgGraphRequest -ModuleName Microsoft.Entra.Beta.Reports -Times 2 -Exactly
    }

    It "Should only request the remaining items from the next page when Top is greater than the page size" {
        Mock -CommandName Invoke-MgGraphRequest -ModuleName Microsoft.Entra.Beta.Reports -MockWith {
            if ($Uri -like "*skiptoken*") {
                return @{ "value" = @(@{ "id" = "last" }) }
            }
            return @{
                "@odata.nextLink" = 'https://graph.microsoft.com/beta/reports/authenticationMethods/userRegistrationDetails?$top=999&$skiptoken=page2'
                "value"           = @(1..999 | ForEach-Object { @{ "id" = "item-$_" } })
            }
        }

        $result = Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -Top 1000
        $result | Should -HaveCount 1000
        Should -Invoke -CommandName Invoke-MgGraphRequest -ModuleName Microsoft.Entra.Beta.Reports -Times 1 -Exactly -ParameterFilter {
            $Uri -like '*$top=1&$skiptoken=page2'
        }
    }

    It "Should execute successfully without throwing an error " {
        # Disable confirmation prompts
        $originalDebugPreference = $DebugPreference
        $DebugPreference = 'Continue'

        try {
            # Act & Assert: Ensure the function doesn't throw an exception
            { Get-EntraBetaAuthenticationMethodUserRegistrationDetailReport -UserRegistrationDetailsId "aaaaaaaa-2222-3333-4444-bbbbbbbbbbbb" -Debug } | Should -Not -Throw
        }
        finally {
            # Restore original confirmation preference
            $DebugPreference = $originalDebugPreference
        }
    } 
}
