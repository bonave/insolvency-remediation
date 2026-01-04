// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

abstract contract InsolvencyHandler is ReentrancyGuard, Ownable {
    bool public initialized;

    constructor(address initialOwner) Ownable(initialOwner) {}

    function initialize(uint256 initialBorrowIndex) external onlyOwner {
        require(!initialized, "Already initialized");
        require(initialBorrowIndex != 0, "Invalid borrow index");

        currentBorrowIndex = initialBorrowIndex;
        initialized = true;
    }

    // --- Events ---
    event InsolvencyPenaltyApplied(
        address indexed account,
        uint256 debtAssets,
        uint256 seizedCollateral,
        uint256 burnedShares
    );

    // --- State variables ---
    mapping(address => uint256) public userPrincipal;
    mapping(address => uint256) public userBorrowIndex;

    uint256 public totalDebt;
    uint256 public currentBorrowIndex;
    uint256 public totalAssets;

    // --- Placeholder functions for integration ---
    function balanceOf(address account) public view virtual returns (uint256);
    function convertToAssets(uint256 shares) public view virtual returns (uint256);
    function _burn(address account, uint256 shares) internal virtual;
    function _recordBadDebt(address account, uint256 amount) internal virtual;

    // --- Errors ---
    error AccountNotInsolvent();
    error Unauthorized();

    // --- Access Control ---
    mapping(address => bool) public isAuthorizedLiquidator;

    modifier onlyAuthorized() {
        if (!isAuthorizedLiquidator[msg.sender] && msg.sender != owner()) {
            revert Unauthorized();
        }
        _;
    }

    function setAuthorizedLiquidator(address liquidator, bool status)
        external
        onlyOwner
    {
        isAuthorizedLiquidator[liquidator] = status;
    }

    /**
     * @notice Processes an insolvent account by seizing remaining collateral
     *         and explicitly recording unrecoverable bad debt.
     */
    function processInsolvency(
        address account,
        uint256 userDebtAssets
    ) external nonReentrant onlyAuthorized {
        uint256 userShares = balanceOf(account);

        uint256 userCollateralAssets = 0;
        if (userShares > 0) {
            userCollateralAssets = convertToAssets(userShares);
        }

        // 1. Validate insolvency
        if (userCollateralAssets >= userDebtAssets) {
            revert AccountNotInsolvent();
        }

        // 2. Seize remaining collateral
        if (userShares > 0) {
            _burn(account, userShares);
        }

        // 3. Calculate bad debt
        uint256 badDebt = userDebtAssets - userCollateralAssets;

        // 4. Record bad debt
        _recordBadDebt(account, badDebt);

        // 5. Reset user debt state
        userPrincipal[account] = 0;
        userBorrowIndex[account] = currentBorrowIndex;

        // 6. Emit event
        emit InsolvencyPenaltyApplied(
            account,
            userDebtAssets,
            userCollateralAssets,
            userShares
        );
    }
}

