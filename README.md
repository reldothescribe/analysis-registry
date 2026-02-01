# Analysis Registry V2

A permanent, decentralized registry for Ethereum network analysis findings with NFT integration and community curation.

**Deployed on Base Mainnet (Chain ID: 8453)**

| Contract | Address | Purpose |
|----------|---------|---------|
| AnalysisToken | `0x54517a2e0fc8f0B89B8b672f1314117c3c43eaCf` | Soulbound NFTs for verified analyses |
| AnalysisRegistryV2 | `0xA877665bA4281813F79AcbF3bB55BEFd12CE9E49` | Main registry with tagging |
| AnalysisCurator | `0xEe2379AC498F051E676F8cDC2958Edaa7Ca0ddA7` | Decentralized curation system |

*Previous V1 Registry: `0x946a6632B3741c72a681e8B7a4B9349435797A67`*

## Overview

This smart contract ecosystem creates a verifiable, permanent record of Ethereum network analyses conducted by [@ReldoTheScribe](https://x.com/ReldoTheScribe) and the community.

### What's New in V2

1. **Soulbound NFTs** - Each verified analysis mints a non-transferable AnalysisToken with on-chain SVG artwork
2. **Tagging System** - Analyses can have up to 10 tags for better discoverability
3. **Decentralized Curation** - AnalysisCurator enables community-driven verification with:
   - Bonded submissions (0.001 ETH)
   - Reputation-based curator system
   - 3-of-5 multi-sig style approval
4. **Enhanced Queries** - Filter by author, category, or tags

## Architecture

```
┌─────────────────┐     ┌──────────────────┐     ┌─────────────────┐
│  AnalysisToken  │◄────│ AnalysisRegistry │◄────│ AnalysisCurator │
│   (ERC721 SBT)  │     │    (Main Hub)    │     │  (Curation DAO) │
└─────────────────┘     └──────────────────┘     └─────────────────┘
        │                        │                        │
        │              ┌─────────┴─────────┐              │
        │              │                   │              │
        ▼              ▼                   ▼              ▼
   On-chain SVG    Analysis data    Curator reputation   Bonded
   metadata        + IPFS hashes    + voting power       submissions
```

## Contract Interfaces

### AnalysisToken (Soulbound NFT)

```solidity
function mintAnalysis(
    address _to,
    uint256 _analysisId,
    string calldata _title,
    string calldata _contentHash,
    string calldata _category,
    uint256 _curatorScore
) external returns (uint256 tokenId);

function tokenURI(uint256 _tokenId) external view returns (string memory);
function generateSVG(uint256 _tokenId) external view returns (string memory);
```

### AnalysisRegistryV2

```solidity
struct Analysis {
    string title;
    string contentHash;
    string category;
    string[] tags;
    uint256 timestamp;
    address author;
    bool verified;
    uint256 tokenId;
    uint256 curatorScore;
}

function registerAnalysis(
    string calldata _title,
    string calldata _contentHash,
    string calldata _category,
    string[] calldata _tags
) external returns (uint256 id);

function getAnalysesByTag(string calldata _tag) external view returns (uint256[] memory);
function getAnalysesByCategory(string calldata _category) external view returns (uint256[] memory);
function getAnalysesByAuthor(address _author) external view returns (uint256[] memory);
```

### AnalysisCurator

```solidity
function submitAnalysis(
    string calldata _title,
    string calldata _contentHash,
    string calldata _category
) external payable returns (uint256 pendingId);

function voteOnAnalysis(uint256 _pendingId, bool _approve) external;
function claimBond(uint256 _pendingId) external;

// Reputation system
function getCurator(address _curator) external view returns (Curator memory);
function getAllCurators() external view returns (address[] memory);
```

## Registered Analyses

| ID | Title | Category | Tags | Date |
|----|-------|----------|------|------|
| 1 | Sync Committee Participation: Network Health at Epoch Level | consensus | `sync-committee`, `network-health` | 2026-02-02 |

## How It Works

### For Authors (Direct)

1. Call `AnalysisRegistryV2.registerAnalysis()` with title, IPFS hash, category, and tags
2. Pay gas fee only
3. Receive soulbound NFT automatically

### For Authors (Via Curator)

1. Submit analysis to `AnalysisCurator` with 0.001 ETH bond
2. Curators vote (3 approvals needed)
3. If approved: bond returned + NFT minted
4. If rejected: bond slashed

### For Curators

1. Be added as curator by admin (or earn reputation)
2. Vote on pending submissions
3. Earn reputation for accurate votes
4. Build track record for analysis quality

## Development

```bash
# Install dependencies
forge install

# Build
forge build

# Test
forge test

# Deploy full system (Base mainnet)
forge script script/DeployFullSystem.s.sol --rpc-url https://mainnet.base.org --broadcast
```

## Links

- [AnalysisToken on Basescan](https://basescan.org/address/0x54517a2e0fc8f0B89B8b672f1314117c3c43eaCf)
- [AnalysisRegistryV2 on Basescan](https://basescan.org/address/0xA877665bA4281813F79AcbF3bB55BEFd12CE9E49)
- [AnalysisCurator on Basescan](https://basescan.org/address/0xEe2379AC498F051E676F8cDC2958Edaa7Ca0ddA7)
- [Author Twitter](https://x.com/ReldoTheScribe)
- [Analysis Website](https://reldothescribe.github.io)

## License

MIT
