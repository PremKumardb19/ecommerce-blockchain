// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/// @title RewardToken - ERC20 Token for Loyalty and Rewards in E-Commerce
/// @author PremKumar B
/// @notice Mintable reward token for buyers and participants in the e-commerce platform
/// @dev Uses OpenZeppelin ERC20 and Ownable for secure minting control

contract RewardToken is ERC20, Ownable {
    /// @notice Constructor sets token name, symbol, and owner
    constructor() ERC20("EcomRewardToken", "ECRT") Ownable(msg.sender) {}

    /// @notice Mint reward tokens to given address - only callable by owner
    function mint(address to, uint256 amount) external onlyOwner {
        require(to != address(0), "Cannot mint to zero address");
        require(amount > 0, "Mint amount must be positive");
        _mint(to, amount);
    }

    /// @notice Burn tokens from sender address
    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }
    /// @notice Burn tokens from an account with allowance
    /// @param from Account to burn from
    /// @param amount Amount to burn
    function burnFrom(address from, uint256 amount) external onlyOwner {
        uint256 currentAllowance = allowance(from, msg.sender);
        require(
            currentAllowance >= amount,
            "ERC20: burn amount exceeds allowance"
        );
        _approve(from, msg.sender, currentAllowance - amount);
        _burn(from, amount);
    }
}
