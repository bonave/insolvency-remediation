// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "../src/InsolvencyHandler.sol";

/// @notice Deployable mock of InsolvencyHandler for testing
contract MockInsolvencyHandler is InsolvencyHandler {
    
    mapping(address => uint256) private _balances;

    constructor(address _owner) {
        _transferOwnership(_owner); // if Ownable
    }

    /// Implement abstract functions

    function balanceOf(address account) public view override returns (uint256) {
        return _balances[account];
    }

    function convertToAssets(uint256 shares) public pure override returns (uint256) {
        // For PoC, assume 1:1
        return shares;
    }

    // Additional helper to set balances for testing
    function setUserState(address user, uint256 balance, uint256 borrowIndex) external {
        _balances[user] = balance;
        // store borrowIndex if needed in your contract
    }
}

