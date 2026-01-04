// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/InsolvencyHandler.sol";

/*//////////////////////////////////////////////////////////////
                        MOCK CONTRACT
//////////////////////////////////////////////////////////////*/

contract InsolvencyHandlerMock is InsolvencyHandler {
    constructor() InsolvencyHandler(msg.sender) {
        currentBorrowIndex = 1e18;
        _totalAssets = 1_000 ether;
    }

    // --- mock state variables ---
    mapping(address => uint256) internal _balances;
    uint256 internal _totalSupply;

    /*//////////////////////////////////////////////////////////////
                              MOCKS
    //////////////////////////////////////////////////////////////*/

    function balanceOf(address account)
        public
        view
        override
        returns (uint256)
    {
        return _balances[account];
    }

    function convertToAssets(uint256 shares)
        public
        view
        override
        returns (uint256)
    {
        // 1 share = 0.8 assets (simulating price drop)
        return (shares * 8) / 10;
    }

    function _burn(address owner, uint256 shares)
        internal
        override
    {
        _balances[owner] -= shares;
        _totalSupply -= shares;
    }

    function _recordBadDebt(address, uint256 amount)
        internal
        override
    {
        _totalAssets -= amount;
    }

    /*//////////////////////////////////////////////////////////////
                        TEST HELPERS
    //////////////////////////////////////////////////////////////*/

    function mintShares(address user, uint256 amount) external {
        _balances[user] += amount;
        _totalSupply += amount;
    }

    function totalSupply() external view returns (uint256) {
        return _totalSupply;
    }
}

/*//////////////////////////////////////////////////////////////
                        TEST CONTRACT
//////////////////////////////////////////////////////////////*/

contract ProcessInsolvencyPoC is Test {
    InsolvencyHandlerMock handler;

    address OWNER = address(0x1);
    address LIQUIDATOR = address(0x2);
    address ALICE = address(0xA);

    function setUp() public {
        vm.prank(OWNER);
        handler = new InsolvencyHandlerMock();

        vm.prank(OWNER);
        handler.transferOwnership(OWNER);

        vm.prank(OWNER);
        handler.setAuthorizedLiquidator(LIQUIDATOR, true);

        // Alice deposits 100 shares
        handler.mintShares(ALICE, 100 ether);
    }

    function test_processInsolvency_success() public {
        /*
            Alice state:
            Shares: 100
            Collateral value: 80
            Debt: 108
            Bad debt: 28
        */
        uint256 userDebtAssets = 108 ether;

        uint256 totalAssetsBefore = handler._totalAssets();
        uint256 aliceSharesBefore = handler.balanceOf(ALICE);

        vm.prank(LIQUIDATOR);
        handler.processInsolvency(ALICE, userDebtAssets);

        // 1. All shares burned
        assertEq(handler.balanceOf(ALICE), 0);

        // 2. Bad debt socialized
        uint256 expectedBadDebt = 28 ether;
        assertEq(
            handler._totalAssets(),
            totalAssetsBefore - expectedBadDebt
        );

        // 3. User debt reset
        assertEq(handler.userPrincipal(ALICE), 0);
        assertEq(
            handler.userBorrowIndex(ALICE),
            handler.currentBorrowIndex()
        );

        // 4. Sanity check
        assertGt(aliceSharesBefore, 0);
    }

    function test_revert_if_not_insolvent() public {
        vm.prank(LIQUIDATOR);
        vm.expectRevert(InsolvencyHandler.AccountNotInsolvent.selector);
        handler.processInsolvency(ALICE, 70 ether);
    }

    function test_revert_if_unauthorized() public {
        vm.expectRevert(InsolvencyHandler.Unauthorized.selector);
        handler.processInsolvency(ALICE, 108 ether);
    }
}
