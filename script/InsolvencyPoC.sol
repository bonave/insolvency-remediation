// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "../src/InsolvencyHandler.sol";

/// @title InsolvencyPoC
/// @notice Proof of Concept demonstrating explicit bad debt realization
/// @dev This contract is NOT production code. It exists purely for audit demonstration.
contract InsolvencyPoC {
    InsolvencyHandler public handler;

    address public constant USER = address(0xBEEF);
    address public constant LIQUIDATOR = address(0xCAFE);

    constructor(InsolvencyHandler _handler) {
        handler = _handler;
    }

    /// @notice Simulates an underwater account and triggers insolvency
    function runPoC() external {
        // Authorize liquidator
        handler.setAuthorizedLiquidator(LIQUIDATOR, true);

        // Set user as underwater
        handler.setUserState({
            user: USER,
            principal: 120 ether,
            collateralAssets: 100 ether
        });

        // Trigger insolvency
        handler.processInsolvency(USER, 120 ether);
    }
}
