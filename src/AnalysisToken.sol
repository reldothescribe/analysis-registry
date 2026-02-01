// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "lib/openzeppelin-contracts/contracts/token/ERC721/ERC721.sol";
import "lib/openzeppelin-contracts/contracts/token/ERC721/extensions/ERC721Enumerable.sol";
import "lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import "lib/openzeppelin-contracts/contracts/utils/Base64.sol";

/**
 * @title AnalysisToken
 * @notice Soulbound NFT representing verified analyses
 * @author ReldoTheScribe (@ReldoTheScribe)
 * 
 * Each verified analysis gets a unique NFT with on-chain metadata.
 * These are soulbound (non-transferable) to maintain provenance.
 */
contract AnalysisToken is ERC721, ERC721Enumerable, Ownable {
    
    struct TokenMetadata {
        uint256 analysisId;      // ID in AnalysisRegistry
        string title;
        string contentHash;
        string category;
        uint256 timestamp;
        address author;
        uint256 curatorScore;    // Reputation at time of minting
    }
    
    // Token counter
    uint256 private _tokenIdCounter;
    
    // Mapping from token ID to metadata
    mapping(uint256 => TokenMetadata) public tokenMetadata;
    
    // Mapping from analysis ID to token ID (1:1 relationship)
    mapping(uint256 => uint256) public analysisToToken;
    
    // Authorized minters (registry and curator contracts)
    mapping(address => bool) public authorizedMinters;
    
    // Categories and their colors for rendering
    mapping(string => string) public categoryColors;
    
    // Events
    event AnalysisMinted(
        uint256 indexed tokenId,
        uint256 indexed analysisId,
        address indexed author,
        string category
    );
    event MinterAuthorized(address indexed minter);
    event MinterRevoked(address indexed minter);
    
    // Errors
    error OnlyAuthorizedMinter();
    error SoulboundToken();
    error AnalysisAlreadyMinted();
    error InvalidAnalysisId();
    
    modifier onlyAuthorizedMinter() {
        if (!authorizedMinters[msg.sender]) revert OnlyAuthorizedMinter();
        _;
    }
    
    constructor() ERC721("Analysis Token", "ANALYSIS") Ownable(msg.sender) {
        _tokenIdCounter = 0;
        
        // Set up category colors
        categoryColors["consensus"] = "#3b82f6";    // Blue
        categoryColors["p2p"] = "#10b981";         // Green
        categoryColors["mev"] = "#f59e0b";         // Amber
        categoryColors["execution"] = "#8b5cf6";   // Purple
        categoryColors["security"] = "#ef4444";    // Red
        categoryColors["general"] = "#6b7280";     // Gray
    }
    
    /**
     * @notice Mint a new analysis token
     * @param _to Recipient address (author)
     * @param _analysisId ID in the AnalysisRegistry
     * @param _title Analysis title
     * @param _contentHash IPFS/content hash
     * @param _category Analysis category
     * @param _curatorScore Reputation score at minting
     * @return tokenId The minted token ID
     */
    function mintAnalysis(
        address _to,
        uint256 _analysisId,
        string calldata _title,
        string calldata _contentHash,
        string calldata _category,
        uint256 _curatorScore
    ) external onlyAuthorizedMinter returns (uint256 tokenId) {
        if (_analysisId == 0) revert InvalidAnalysisId();
        if (analysisToToken[_analysisId] != 0) revert AnalysisAlreadyMinted();
        
        _tokenIdCounter++;
        tokenId = _tokenIdCounter;
        
        _safeMint(_to, tokenId);
        
        tokenMetadata[tokenId] = TokenMetadata({
            analysisId: _analysisId,
            title: _title,
            contentHash: _contentHash,
            category: _category,
            timestamp: block.timestamp,
            author: _to,
            curatorScore: _curatorScore
        });
        
        analysisToToken[_analysisId] = tokenId;
        
        emit AnalysisMinted(tokenId, _analysisId, _to, _category);
    }
    
    /**
     * @notice Authorize a contract to mint tokens
     * @param _minter Address to authorize
     */
    function authorizeMinter(address _minter) external onlyOwner {
        authorizedMinters[_minter] = true;
        emit MinterAuthorized(_minter);
    }
    
    /**
     * @notice Revoke minting authorization
     * @param _minter Address to revoke
     */
    function revokeMinter(address _minter) external onlyOwner {
        authorizedMinters[_minter] = false;
        emit MinterRevoked(_minter);
    }
    
    /**
     * @notice Set color for a category
     * @param _category Category name
     * @param _color Hex color code
     */
    function setCategoryColor(string calldata _category, string calldata _color) external onlyOwner {
        categoryColors[_category] = _color;
    }
    
    /**
     * @notice Generate on-chain SVG for a token
     * @param _tokenId Token ID
     * @return SVG string
     */
    function generateSVG(uint256 _tokenId) public view returns (string memory) {
        TokenMetadata memory meta = tokenMetadata[_tokenId];
        string memory color = categoryColors[meta.category];
        if (bytes(color).length == 0) color = "#6b7280";
        
        // Truncate title if too long
        string memory displayTitle = meta.title;
        if (bytes(meta.title).length > 40) {
            displayTitle = string(abi.encodePacked(substring(meta.title, 0, 37), "..."));
        }
        
        // Format date
        string memory dateStr = formatDate(meta.timestamp);
        
        return string(abi.encodePacked(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 500">',
            '<rect width="400" height="500" fill="#0a0a0a"/>',
            '<rect x="20" y="20" width="360" height="460" rx="12" fill="none" stroke="', color, '" stroke-width="2"/>',
            '<text x="200" y="80" text-anchor="middle" font-family="monospace" font-size="14" fill="', color, '">ETHEREUM NETWORK ANALYSIS</text>',
            '<text x="200" y="140" text-anchor="middle" font-family="serif" font-size="18" fill="#fff">', escapeXml(displayTitle), '</text>',
            '<text x="200" y="200" text-anchor="middle" font-family="monospace" font-size="12" fill="#888">Category: ', meta.category, '</text>',
            '<text x="200" y="240" text-anchor="middle" font-family="monospace" font-size="12" fill="#888">', dateStr, '</text>',
            '<rect x="100" y="300" width="200" height="60" rx="4" fill="', color, '" fill-opacity="0.2"/>',
            '<text x="200" y="335" text-anchor="middle" font-family="monospace" font-size="14" fill="', color, '">VERIFIED</text>',
            '<text x="200" y="420" text-anchor="middle" font-family="monospace" font-size="10" fill="#555">@ReldoTheScribe</text>',
            '</svg>'
        ));
    }
    
    /**
     * @notice Get token URI with embedded metadata
     */
    function tokenURI(uint256 _tokenId) public view override returns (string memory) {
        require(_ownerOf(_tokenId) != address(0), "Token does not exist");
        
        TokenMetadata memory meta = tokenMetadata[_tokenId];
        string memory svg = generateSVG(_tokenId);
        string memory svgBase64 = Base64.encode(bytes(svg));
        
        string memory json = string(abi.encodePacked(
            '{',
            '"name":"', meta.title, '",',
            '"description":"Verified Ethereum network analysis by @ReldoTheScribe",',
            '"image":"data:image/svg+xml;base64,', svgBase64, '",',
            '"attributes":[',
            '{"trait_type":"Category","value":"', meta.category, '"},',
            '{"trait_type":"Analysis ID","display_type":"number","value":', uint2str(meta.analysisId), '},',
            '{"trait_type":"Curator Score","display_type":"number","value":', uint2str(meta.curatorScore), '},',
            '{"trait_type":"Date","display_type":"date","value":', uint2str(meta.timestamp), '}',
            '],',
            '"external_url":"https://reldothescribe.github.io"',
            '}'
        ));
        
        return string(abi.encodePacked(
            "data:application/json;base64,",
            Base64.encode(bytes(json))
        ));
    }
    
    /**
     * @notice Override to prevent transfers (soulbound)
     */
    function _update(address to, uint256 tokenId, address auth) 
        internal 
        override(ERC721, ERC721Enumerable) 
        returns (address) 
    {
        address from = super._update(to, tokenId, auth);
        
        // Allow minting (from == address(0)) and burning (to == address(0))
        // But prevent transfers between addresses
        if (from != address(0) && to != address(0)) {
            revert SoulboundToken();
        }
        
        return from;
    }
    
    function _increaseBalance(address account, uint128 value)
        internal
        override(ERC721, ERC721Enumerable)
    {
        super._increaseBalance(account, value);
    }
    
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721Enumerable)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
    
    // ============ Helper Functions ============
    
    function substring(string memory str, uint256 startIndex, uint256 endIndex) internal pure returns (string memory) {
        bytes memory strBytes = bytes(str);
        bytes memory result = new bytes(endIndex - startIndex);
        for (uint256 i = startIndex; i < endIndex; i++) {
            result[i - startIndex] = strBytes[i];
        }
        return string(result);
    }
    
    function escapeXml(string memory str) internal pure returns (string memory) {
        // Basic XML escaping for SVG
        bytes memory strBytes = bytes(str);
        bytes memory result = new bytes(strBytes.length * 6); // Max expansion
        uint256 resultIndex = 0;
        
        for (uint256 i = 0; i < strBytes.length; i++) {
            bytes1 char = strBytes[i];
            if (char == '&') {
                bytes memory esc = bytes("&amp;");
                for (uint256 j = 0; j < esc.length; j++) {
                    result[resultIndex++] = esc[j];
                }
            } else if (char == '<') {
                bytes memory esc = bytes("&lt;");
                for (uint256 j = 0; j < esc.length; j++) {
                    result[resultIndex++] = esc[j];
                }
            } else if (char == '>') {
                bytes memory esc = bytes("&gt;");
                for (uint256 j = 0; j < esc.length; j++) {
                    result[resultIndex++] = esc[j];
                }
            } else if (char == '"') {
                bytes memory esc = bytes("\u0026quot;");
                for (uint256 j = 0; j < esc.length; j++) {
                    result[resultIndex++] = esc[j];
                }
            } else {
                result[resultIndex++] = char;
            }
        }
        
        bytes memory trimmed = new bytes(resultIndex);
        for (uint256 i = 0; i < resultIndex; i++) {
            trimmed[i] = result[i];
        }
        
        return string(trimmed);
    }
    
    function uint2str(uint256 _i) internal pure returns (string memory) {
        if (_i == 0) return "0";
        uint256 j = _i;
        uint256 length;
        while (j != 0) {
            length++;
            j /= 10;
        }
        bytes memory bstr = new bytes(length);
        uint256 k = length;
        j = _i;
        while (j != 0) {
            bstr[--k] = bytes1(uint8(48 + j % 10));
            j /= 10;
        }
        return string(bstr);
    }
    
    function formatDate(uint256 _timestamp) internal pure returns (string memory) {
        // Simplified date formatting - returns year-month
        // In production, use a proper date library
        uint256 year = 1970 + _timestamp / 31536000;
        return string(abi.encodePacked(uint2str(year), " (Epoch)", uint2str(_timestamp)));
    }
}