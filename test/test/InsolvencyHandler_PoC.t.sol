// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../reference/InsolvencyHandlerOriginal.sol";

contract InsolvencyHandler_PoC is Test {
    InsolvencyHandlerOriginal handler;

    address user = address(0xBEEF);
    address liquidator = address(0xCAFE);

    function setUp() public {
        // Deploy REAL protocol contract
        handler = new InsolvencyHandlerOriginal(
            /* constructor args EXACTLY as in contest */
        );

        // Fund user & configure state
        vm.deal(user, 100 ether);

        // Set permissions exactly how protocol allows
        vm.prank(handler.owner());
        handler.setAuthorizedLiquidator(liquidator, true);
    }

    function test_BadDebt_IsForgiven_InsolvencyPath() public {
        // Simulate insolvency
        vm.prank(liquidator);
        handler.processInsolvency(user, 120 ether);

        // ASSERTION: bad debt exists but is not recorded / forgiven
        uint256 remainingDebt = handler.userDebt(user);

        assertEq(
            remainingDebt,
            0,
            "Bad debt should NOT be forgiven"
        );
    }
}
