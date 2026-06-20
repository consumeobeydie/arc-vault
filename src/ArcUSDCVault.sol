// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC4626} from "@openzeppelin/contracts/token/ERC20/extensions/ERC4626.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/// @title ArcUSDCVault
/// @notice ERC-4626 tokenized vault for native USDC on Arc Testnet.
/// @dev Deposits native USDC-denominated ERC-20 (Arc Testnet USDC) and issues
///      shares representing proportional ownership of vault assets. Includes
///      an agent-yield deposit path so Multi-Agent Orchestrator mission
///      payouts can be routed directly into the vault on behalf of an agent.
contract ArcUSDCVault is ERC4626, Ownable {
    using SafeERC20 for IERC20;
    /// @notice Emitted when yield is deposited into the vault by the owner,
    ///         increasing the value of all outstanding shares.
    event YieldDeposited(address indexed depositor, uint256 amount, uint256 newTotalAssets);

    /// @notice Emitted when an agent mission payout is routed into the vault
    ///         on behalf of an agent address.
    event AgentYieldDeposited(address indexed agent, uint256 missionId, uint256 amount, uint256 sharesMinted);

    constructor(IERC20 asset_)
        ERC20("Arc USDC Vault Share", "avUSDC")
        ERC4626(asset_)
        Ownable(msg.sender)
    {}

    /// @notice Allows the vault owner to inject yield directly, increasing
    ///         the value of all outstanding shares without minting new ones.
    /// @param amount The amount of underlying USDC to add as yield.
    function depositYield(uint256 amount) external onlyOwner {
        require(amount > 0, "ArcUSDCVault: zero yield");
        IERC20(asset()).safeTransferFrom(msg.sender, address(this), amount);
        emit YieldDeposited(msg.sender, amount, totalAssets());
    }

    /// @notice Deposits USDC into the vault on behalf of an agent, tagging
    ///         the deposit with a mission ID for on-chain traceability. This
    ///         lets a Multi-Agent Orchestrator route mission payouts directly
    ///         into yield-bearing vault shares instead of raw USDC.
    /// @param agent The agent address that will receive the minted shares.
    /// @param missionId The orchestrator mission ID this deposit originated from.
    /// @param amount The amount of underlying USDC to deposit.
    /// @return shares The number of vault shares minted to the agent.
    function depositForAgent(address agent, uint256 missionId, uint256 amount)
        external
        returns (uint256 shares)
    {
        require(agent != address(0), "ArcUSDCVault: zero agent");
        shares = deposit(amount, agent);
        emit AgentYieldDeposited(agent, missionId, amount, shares);
    }
}

