// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Script.sol";
import "../src/AnalysisToken.sol";
import "../src/AnalysisRegistryV2.sol";
import "../src/AnalysisCurator.sol";

/**
 * @title DeployFullSystem
 * @notice Deploy the complete Analysis Registry ecosystem
 * 
 * Deploy order:
 * 1. AnalysisToken (ERC721)
 * 2. AnalysisRegistryV2 (with token address)
 * 3. AnalysisCurator (with registry address)
 * 4. Authorize registry and curator as minters
 */
contract DeployFullSystem is Script {
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("Deployer:", deployer);
        
        vm.startBroadcast(deployerPrivateKey);
        
        // 1. Deploy AnalysisToken
        AnalysisToken token = new AnalysisToken();
        console.log("AnalysisToken deployed at:", address(token));
        
        // 2. Deploy AnalysisRegistryV2
        AnalysisRegistryV2 registry = new AnalysisRegistryV2(address(token));
        console.log("AnalysisRegistryV2 deployed at:", address(registry));
        
        // 3. Deploy AnalysisCurator
        AnalysisCurator curator = new AnalysisCurator(address(registry));
        console.log("AnalysisCurator deployed at:", address(curator));
        
        // 4. Authorize registry and curator to mint tokens
        token.authorizeMinter(address(registry));
        token.authorizeMinter(address(curator));
        console.log("Authorized minters: registry and curator");
        
        // 5. Add curator contract as a curator in registry
        registry.addCurator(address(curator));
        console.log("Added curator contract to registry");
        
        vm.stopBroadcast();
        
        // Output summary
        console.log("\n=== Deployment Summary ===");
        console.log("Network: Base Mainnet");
        console.log("AnalysisToken:", address(token));
        console.log("AnalysisRegistryV2:", address(registry));
        console.log("AnalysisCurator:", address(curator));
        console.log("=========================\n");
    }
}
