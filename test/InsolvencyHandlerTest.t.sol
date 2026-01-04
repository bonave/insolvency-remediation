// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/InsolvencyHandler.sol";

/// @notice Mock implementation of InsolvencyHandler for testing purposes
contract InsolvencyHandlerMock is InsolvencyHandler {
    mapping(address => uint256) private _balances;

    constructor(address owner_) InsolvencyHandler(owner_) {}

    // ------------------------------
    // Mock balance manipulation
    // ------------------------------
    function setBalance(address user, uint256 amount) external {
        _balances[user] = amount;
    }

    // ------------------------------
    // Implement abstract functions
    // ------------------------------
    function balanceOf(address account) public view override returns (uint256) {
        return _balances[account];
    }

    function convertToAssets(uint256 shares) public pure override returns (uint256) {
        return shares; // 1:1 mapping for testing
    }

    function _burn(address owner, uint256 shares) internal override {
        _balances[owner] -= shares;
    }

    function _recordBadDebt(address owner, uint256 amount) internal override {
        emit BadDebtRecorded(owner, amount);
    }

    // ------------------------------
    // Events
    // ------------------------------
    event BadDebtRecorded(address indexed owner, uint256 amount);

    // ------------------------------
    // Mock totalAssets helpers
    // ------------------------------
    uint256 public _totalAssets;

    /// @notice Set totalAssets for testing
    function setTotalAssets(uint256 amount) external {
        _totalAssets = amount;
    }

    /// @notice Decrease totalAssets for testing
    function decreaseTotalAssets(uint256 amount) external {
        _totalAssets -= amount;
    }
}

/// @notice Test contract using Foundry
contract InsolvencyHandlerTest is Test {
    InsolvencyHandlerMock handler;
    address owner = address(0xABCD);
    address user = address(0x1234);

    function setUp() public {
        handler = new InsolvencyHandlerMock(owner);
        handler.initialize(1); // Set initial borrow index
    }

    // ------------------------------
    // Test insolvency with bad debt
    // ------------------------------
    function testProcessInsolvency_BadDebt() public {
        handler.setBalance(user, 100 ether);
        uint256 userDebt = 150 ether;

        // Expect event
        vm.expectEmit(true, true, true, true);
        emit InsolvencyHandlerMock.BadDebtRecorded(user, 50 ether);

        handler.processInsolvency(user, userDebt);

        assertEq(handler.balanceOf(user), 0);
        assertEq(handler.userPrincipal(user), 0);
    }

    // ------------------------------
    // Test revert if user is solvent
    // ------------------------------
    function testProcessInsolvency_RevertsIfNotInsolvent() public {
        handler.setBalance(user, 200 ether);
        uint256 userDebt = 150 ether;

        vm.expectRevert(InsolvencyHandler.AccountNotInsolvent.selector);
        handler.processInsolvency(user, userDebt);
    }

    // ------------------------------
    // Test access control for liquidators
    // ------------------------------
    function testOnlyAuthorizedLiquidator() public {
        handler.setBalance(user, 50 ether);
        uint256 userDebt = 100 ether;

        // Unauthorized caller should revert
        vm.expectRevert(InsolvencyHandler.Unauthorized.selector);
        vm.prank(address(0xBAD));
        handler.processInsolvency(user, userDebt);

        // Authorize this contract
        handler.setAuthorizedLiquidator(address(this), true);

        handler.processInsolvency(user, userDebt);
        assertEq(handler.balanceOf(user), 0);
    }
}
