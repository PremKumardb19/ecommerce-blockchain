// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";

/// @title AccessControl Module for Blockchain E-Commerce
/// @author PremKumar B
/// @notice Implements role-based access control for modular smart contracts
/// @dev Extends OpenZeppelin's AccessControl with predefined roles

contract AccessControlModule is AccessControl {
    bytes32 public constant ADMIN_ROLE = DEFAULT_ADMIN_ROLE;
    bytes32 public constant VENDOR_ROLE = keccak256("VENDOR_ROLE");
    bytes32 public constant BUYER_ROLE = keccak256("BUYER_ROLE");

    constructor() {
        _grantRole(ADMIN_ROLE, msg.sender);
        _grantRole(VENDOR_ROLE, msg.sender);
        _grantRole(BUYER_ROLE, msg.sender);
    }

    modifier onlyAdmin() {
        require(hasRole(ADMIN_ROLE, msg.sender), "Restricted to admins");
        _;
    }

    modifier onlyVendor() {
        require(hasRole(VENDOR_ROLE, msg.sender), "Restricted to vendors");
        _;
    }

    modifier onlyBuyer() {
        require(hasRole(BUYER_ROLE, msg.sender), "Restricted to buyers");
        _;
    }

    function grantRoleTo(bytes32 role, address account) external onlyAdmin {
        require(account != address(0), "Invalid address");
        grantRole(role, account);
    }

    function revokeRoleFrom(bytes32 role, address account) external onlyAdmin {
        require(account != address(0), "Invalid address");
        revokeRole(role, account);
    }

    function hasSpecificRole(bytes32 role, address account) external view returns (bool) {
        return hasRole(role, account);
    }
}
