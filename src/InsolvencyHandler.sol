// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title InsolvencyHandler
/// @notice Handles explicit insolvency resolution and bad debt realization
/// @dev Abstract by design – protocol integrations must implement hooks
abstract contract InsolvencyHandler is ReentrancyGuard, Ownable {
    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/

    event InsolvencyPenaltyApplied(
        address indexed account,
        uint256 totalDebtAssets,
        uint256 seizedCollateralAssets,
        uint256 burnedShares
    );

    /*//////////////////////////////////////////////////////////////
                                STORAGE
    //////////////////////////////////////////////////////////////*/

    mapping(address => uint256) public userPrincipal;
    mapping(address => uint256) public userBorrowIndex;

    mapping(address => bool) public isAuthorizedLiquidator;

    uint256 public totalDebt;
    uint256 public currentBorrowIndex;

    /*//////////////////////////////////////////////////////////////
                                ERRORS
    //////////////////////////////////////////////////////////////*/

    error AccountNotInsolvent();
    error Unauthorized();

    /*//////////////////////////////////////////////////////////////
                              MODIFIERS
    //////////////////////////////////////////////////////////////*/

    modifier onlyAuthorized() {
        if (msg.sender != owner() && !isAuthorizedLiquidator[msg.sender]) {
            revert Unauthorized();
        }
        _;
    }

    /*//////////////////////////////////////////////////////////////
                          CONSTRUCTOR / ADMIN
    //////////////////////////////////////////////////////////////*/

    constructor(address initialOwner) Ownable(initialOwner) {}

    function setAuthorizedLiquidator(
        address liquidator,
        bool authorized
    ) external onlyOwner {
        isAuthorizedLiquidator[liquidator] = authorized;
    }

    /*//////////////////////////////////////////////////////////////
                        REQUIRED INTEGRATION HOOKS
    //////////////////////////////////////////////////////////////*/

    /// @notice Returns share balance used as collateral
    function balanceOf(address account)
        public
        view
        virtual
        returns (uint256);

    /// @notice Converts shares into asset value
    function convertToAssets(uint256 shares)
        public
        view
        virtual
        returns (uint256);

    /// @notice Burns collateral shares
    function _burn(address account, uint256 shares)
        internal
        virtual;

    /// @notice Records unrecoverable protocol bad debt
    function _recordBadDebt(address account, uint256 amount)
        internal
        virtual;

    /*//////////////////////////////////////////////////////////////
                        INSOLVENCY RESOLUTION
    //////////////////////////////////////////////////////////////*/

    /// @notice Seizes remaining collateral and explicitly realizes bad debt
    /// @dev Prevents silent debt forgiveness by forcing accounting
    function processInsolvency(
        address account,
        uint256 userDebtAssets
    ) external nonReentrant onlyAuthorized {
        uint256 shares = balanceOf(account);

        uint256 collateralAssets =
            shares == 0 ? 0 : convertToAssets(shares);

        // Insolvency check
        if (collateralAssets >= userDebtAssets) {
            revert AccountNotInsolvent();
        }

        // Burn remaining collateral
        if (shares > 0) {
            _burn(account, shares);
        }

        // Explicit bad debt realization
        uint256 badDebt = userDebtAssets - collateralAssets;
        _recordBadDebt(account, badDebt);

        // Reset borrower state
        userPrincipal[account] = 0;
        userBorrowIndex[account] = currentBorrowIndex;

        emit InsolvencyPenaltyApplied(
            account,
            userDebtAssets,
            collateralAssets,
            shares
        );
    }
}
