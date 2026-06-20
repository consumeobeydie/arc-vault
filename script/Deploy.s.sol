// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ArcUSDCVault} from "../src/ArcUSDCVault.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract DeployScript is Script {
    address constant ARC_TESTNET_USDC = 0x3600000000000000000000000000000000000000;

    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);

        ArcUSDCVault vault = new ArcUSDCVault(IERC20(ARC_TESTNET_USDC));

        console.log("ArcUSDCVault deployed at:", address(vault));
        console.log("Underlying asset (Arc Testnet USDC):", ARC_TESTNET_USDC);
        console.log("Vault share token name:", vault.name());
        console.log("Vault share token symbol:", vault.symbol());

        vm.stopBroadcast();
    }
}
