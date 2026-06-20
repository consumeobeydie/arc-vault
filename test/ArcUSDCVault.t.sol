// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ArcUSDCVault} from "../src/ArcUSDCVault.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract MockUSDC is ERC20 {
    constructor() ERC20("Mock USDC", "mUSDC") {
        _mint(msg.sender, 1_000_000e6);
    }

    function decimals() public pure override returns (uint8) {
        return 6;
    }
}

contract ArcUSDCVaultTest is Test {
    ArcUSDCVault public vault;
    MockUSDC public usdc;

    address public owner = address(this);
    address public alice = address(0xA11CE);
    address public bob = address(0xB0B);
    address public agentA = address(0xAAA1);

    function setUp() public {
        usdc = new MockUSDC();
        vault = new ArcUSDCVault(IERC20(address(usdc)));

        usdc.transfer(alice, 10_000e6);
        usdc.transfer(bob, 10_000e6);

        vm.prank(alice);
        usdc.approve(address(vault), type(uint256).max);
        vm.prank(bob);
        usdc.approve(address(vault), type(uint256).max);
        usdc.approve(address(vault), type(uint256).max);
    }

    function testInitialState() public view {
        assertEq(vault.name(), "Arc USDC Vault Share");
        assertEq(vault.symbol(), "avUSDC");
        assertEq(vault.decimals(), 6);
        assertEq(vault.totalAssets(), 0);
        assertEq(vault.totalSupply(), 0);
    }

    function testDeposit() public {
        vm.prank(alice);
        uint256 shares = vault.deposit(1_000e6, alice);

        assertEq(shares, 1_000e6, "first deposit should mint 1:1 shares");
        assertEq(vault.balanceOf(alice), 1_000e6);
        assertEq(vault.totalAssets(), 1_000e6);
        assertEq(usdc.balanceOf(address(vault)), 1_000e6);
    }

    function testWithdraw() public {
        vm.prank(alice);
        vault.deposit(1_000e6, alice);

        vm.prank(alice);
        uint256 shares = vault.withdraw(400e6, alice, alice);

        assertEq(shares, 400e6);
        assertEq(vault.balanceOf(alice), 600e6);
        assertEq(usdc.balanceOf(alice), 10_000e6 - 1_000e6 + 400e6);
    }

    function testRedeem() public {
        vm.prank(alice);
        vault.deposit(1_000e6, alice);

        vm.prank(alice);
        uint256 assets = vault.redeem(1_000e6, alice, alice);

        assertEq(assets, 1_000e6);
        assertEq(vault.balanceOf(alice), 0);
    }

    function testMultipleDepositorsProportionalShares() public {
        vm.prank(alice);
        vault.deposit(1_000e6, alice);

        vm.prank(bob);
        vault.deposit(1_000e6, bob);

        assertEq(vault.balanceOf(alice), 1_000e6);
        assertEq(vault.balanceOf(bob), 1_000e6);
        assertEq(vault.totalAssets(), 2_000e6);
    }

    function testYieldIncreasesShareValue() public {
        vm.prank(alice);
        vault.deposit(1_000e6, alice);

        // Owner injects 100 USDC of yield
        usdc.approve(address(vault), 100e6);
        vault.depositYield(100e6);

        assertEq(vault.totalAssets(), 1_100e6);

        // Alice's shares are now worth more underlying USDC
        uint256 aliceAssetValue = vault.convertToAssets(vault.balanceOf(alice));
        assertApproxEqAbs(aliceAssetValue, 1_100e6, 1, "alice shares should now be worth ~1100 USDC");
    }

    function testYieldBenefitsExistingHoldersOnly() public {
        vm.prank(alice);
        vault.deposit(1_000e6, alice);

        usdc.approve(address(vault), 100e6);
        vault.depositYield(100e6);

        // Bob deposits after yield, should get fewer shares for the same USDC
        vm.prank(bob);
        uint256 bobShares = vault.deposit(1_000e6, bob);

        assertLt(bobShares, 1_000e6, "bob should receive fewer shares post-yield");
    }

    function testDepositYieldRevertsForNonOwner() public {
        usdc.transfer(alice, 100e6);
        vm.prank(alice);
        usdc.approve(address(vault), 100e6);

        vm.prank(alice);
        vm.expectRevert();
        vault.depositYield(100e6);
    }

    function testDepositYieldRevertsOnZero() public {
        vm.expectRevert(bytes("ArcUSDCVault: zero yield"));
        vault.depositYield(0);
    }

    function testDepositForAgent() public {
        usdc.approve(address(vault), 500e6);
        uint256 shares = vault.depositForAgent(agentA, 2, 500e6);

        assertEq(shares, 500e6);
        assertEq(vault.balanceOf(agentA), 500e6);
    }

    function testDepositForAgentRevertsOnZeroAddress() public {
        usdc.approve(address(vault), 500e6);
        vm.expectRevert(bytes("ArcUSDCVault: zero agent"));
        vault.depositForAgent(address(0), 2, 500e6);
    }

    function testDepositForAgentEmitsEvent() public {
        usdc.approve(address(vault), 500e6);

        vm.expectEmit(true, false, false, true);
        emit ArcUSDCVault.AgentYieldDeposited(agentA, 2, 500e6, 500e6);

        vault.depositForAgent(agentA, 2, 500e6);
    }

    function testFullDepositWithdrawCycleWithYield() public {
        vm.prank(alice);
        vault.deposit(2_000e6, alice);

        vm.prank(bob);
        vault.deposit(1_000e6, bob);

        usdc.approve(address(vault), 300e6);
        vault.depositYield(300e6);

        // Total assets: 3300, total shares: 3000
        // Alice owns 2000/3000 shares -> entitled to 2200 USDC
        uint256 aliceValue = vault.convertToAssets(vault.balanceOf(alice));
        uint256 bobValue = vault.convertToAssets(vault.balanceOf(bob));

        assertApproxEqAbs(aliceValue, 2_200e6, 1);
        assertApproxEqAbs(bobValue, 1_100e6, 1);

        uint256 aliceShares = vault.balanceOf(alice);
        vm.prank(alice);
        vault.redeem(aliceShares, alice, alice);

        assertApproxEqAbs(usdc.balanceOf(alice), 10_000e6 - 2_000e6 + 2_200e6, 1);
    }
}
