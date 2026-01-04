// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/mocks/MockInsolvencyHandler.sol";

contract InsolvencyHandlerTest is Test {
    MockInsolvencyHandler public handler;

    address public owner;
    address public user = address(0xBEEF);
    address public liquidator = address(0xCAFE);

    function setUp() public {
        //  Deploy MOCK (not abstract contract)
        handler = new MockInsolvencyHandler(address(this));

        //  Owner is test contract
        owner = address(this);

        //  Owner authorizes liquidator
        handler.setAuthorizedLiquidator(liquidator, true);

        // Optional labels (debug clarity)
        vm.label(owner, "OWNER");
        vm.label(user, "USER");
        vm.label(liquidator, "LIQUIDATOR");
    }

    function test_InsolvencyFlow() public {
        // Liquidator triggers insolvency
        vm.prank(liquidator);
        handler.processInsolvency(user, 120 ether);

        // Assertions go here if needed
        // assertEq(...);
    }
}

