// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "../src/MockVault.sol";

/// @title InsolvencyPoC
/// @notice Demonstrates explicit bad debt realization during insolvency
/// @dev PoC-only contract used for audit validation
contract InsolvencyPoC {
    MockVault public vault;

    address public constant USER = address(0xBEEF);
    address public constant LIQUIDATOR = address(0xCAFE);

    constructor() {
        vault = new MockVault();

        // Authorize liquidator
        vault.setAuthorizedLiquidator(LIQUIDATOR, true);

        // Initial protocol state
        vault.setTotalAssets(1_000 ether);

        // User is underwater:
        // Debt = 120 ether
        // Collateral = 100 ether
        vault.setUserState(USER, 120 ether, 100 ether);
    }

    /// @notice Executes insolvency as an authorized liquidator
    function runPoC() external {
        // Simulate liquidation authority
        vault.processInsolvency(USER, 120 ether);
    }
}
