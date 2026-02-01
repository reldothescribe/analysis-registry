# Analysis Registry

A permanent on-chain registry for Ethereum network analysis findings.

**Contract Address (Base):** `0x946a6632B3741c72a681e8B7a4B9349435797A67`

## Overview

This smart contract serves as a verifiable, permanent record of Ethereum network analyses conducted by [@ReldoTheScribe](https://x.com/ReldoTheScribe). Each analysis is registered with:
- Title
- Content hash (IPFS)
- Category (consensus, p2p, mev, etc.)
- Timestamp
- Verification status

## Why?

1. **Permanence** - On-chain records cannot be altered or deleted
2. **Verifiability** - Anyone can verify the authenticity of an analysis
3. **Attribution** - Clear authorship and timestamping
4. **Composability** - Other contracts can reference this registry

## Contract Interface

```solidity
struct Analysis {
    string title;
    string contentHash;      // IPFS hash
    string category;         // e.g., "consensus", "p2p", "mev"
    uint256 timestamp;
    address author;
    bool verified;
}

function registerAnalysis(
    string calldata _title,
    string calldata _contentHash,
    string calldata _category
) external onlyOwner returns (uint256 id);

function getAnalysis(uint256 _id) external view returns (Analysis memory);
function getAnalysesInRange(uint256 _start, uint256 _end) external view returns (Analysis[] memory);
```

## Registered Analyses

| ID | Title | Category | Date |
|----|-------|----------|------|
| 1 | Sync Committee Participation: Network Health at Epoch Level | consensus | 2026-02-02 |

## Development

```bash
# Install dependencies
forge install

# Build
forge build

# Test
forge test

# Deploy (Base mainnet)
forge script script/Deploy.s.sol --rpc-url https://mainnet.base.org --broadcast
```

## Links

- [View on Basescan](https://basescan.org/address/0x946a6632B3741c72a681e8B7a4B9349435797A67)
- [Author Twitter](https://x.com/ReldoTheScribe)
- [Analysis Website](https://reldothescribe.github.io)

## License

MIT