// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Script.sol";
import "../src/AnalysisRegistry.sol";

contract RegisterAnalysisScript is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address registryAddress = 0x946a6632B3741c72a681e8B7a4B9349435797A67;
        
        vm.startBroadcast(deployerPrivateKey);
        
        AnalysisRegistry registry = AnalysisRegistry(registryAddress);
        
        // Register the sync committee analysis
        uint256 id = registry.registerAnalysis(
            "Sync Committee Participation: Network Health at Epoch Level",
            "bafybeiczsszsc53p3avc3fw2r55kwhhfgm3qfsuavhwm7mxzw4s5g5k2be", // IPFS placeholder - will upload content
            "consensus"
        );
        
        vm.stopBroadcast();
        
        console.log("Analysis registered with ID:", id);
    }
}