// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Script.sol";
import "../src/AnalysisRegistry.sol";

contract DeployScript is Script {
    function run() external {
        // Load private key from environment
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy the registry
        AnalysisRegistry registry = new AnalysisRegistry();
        
        vm.stopBroadcast();
        
        console.log("AnalysisRegistry deployed at:", address(registry));
    }
}