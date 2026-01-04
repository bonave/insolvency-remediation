// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title MockVault
/// @notice Minimal mock contract to test InsolvencyHandler PoC
contract MockVault {

    // --- State ---
    uint256 public totalAssets;
    address public owner;

    struct UserState {
        uint256 balance;
        uint256 borrowIndex;
    }

    mapping(address => UserState) public users;
    mapping(address => bool) public authorizedLiquidators;

    // --- Events ---
    event InsolvencyProcessed(address indexed user, uint256 debtPaid);

    constructor() {
        owner = msg.sender;
    }

    // --- Admin functions ---
    function setAuthorizedLiquidator(address liquidator, bool authorized) external {
        require(msg.sender == owner, "Ownable: caller is not the owner");
        authorizedLiquidators[liquidator] = authorized;
    }

    function setTotalAssets(uint256 _totalAssets) external {
        require(msg.sender == owner, "Ownable: caller is not the owner");
        totalAssets = _totalAssets;
    }

    function setUserState(address user, uint256 balance, uint256 borrowIndex) external {
        require(msg.sender == owner, "Ownable: caller is not the owner");
        users[user] = UserState(balance, borrowIndex);
    }

    // --- PoC function ---
    function processInsolvency(address user, uint256 withdrawAmount) external {
        require(authorizedLiquidators[msg.sender], "Not authorized");

        UserState storage state = users[user];

        if (withdrawAmount > state.balance) {
            // Pay what you can (explicit bad debt scenario)
            emit InsolvencyProcessed(user, state.balance);
            state.balance = 0;
        } else {
            state.balance -= withdrawAmount;
            emit InsolvencyProcessed(user, withdrawAmount);
        }
    }

    // --- Helper getter ---
    function getUserState(address user) external view returns (uint256 balance, uint256 borrowIndex) {
        UserState storage state = users[user];
        return (state.balance, state.borrowIndex);
    }
}
