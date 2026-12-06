// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721Enumerable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

/// 10,000 punks. The first 999 are free. After that the price starts at basePrice
/// and doubles for every 150 punks minted ahead of pace; when the mint slows down it
/// falls back to basePrice (never below). A 5% fee is added on paid mints.
/// Unused ETH is refunded. Per-wallet cap applies.
contract Punks is ERC721Enumerable, Ownable, ReentrancyGuard {
    using Strings for uint256;

    uint256 public constant MAX = 10000;
    uint256 public constant FREE = 999;
    uint256 public constant FEE_BPS = 500; // 5%
    uint256 public constant STEP = 150;
    uint256 public immutable basePrice; // wei per punk, e.g. 0.0005 ether
    uint256 public immutable start;
    uint256 public immutable duration; // e.g. 48 hours

    uint256 public maxPerWallet = 5;
    uint256 public nextId;
    address public treasury;
    address public feeRecipient;
    string public baseURI;
    mapping(address => uint256) public mintedBy;

    constructor(
        string memory name_, string memory symbol_, string memory baseURI_,
        uint256 basePrice_, uint256 start_, uint256 duration_,
        address treasury_, address feeRecipient_
    ) ERC721(name_, symbol_) Ownable(msg.sender) {
        baseURI = baseURI_; basePrice = basePrice_; start = start_; duration = duration_;
        treasury = treasury_; feeRecipient = feeRecipient_;
    }

    function freeLeft() public view returns (uint256) {
        return nextId >= FREE ? 0 : FREE - nextId;
    }

    /// Price for one paid punk (before the 5% fee).
    function price() public view returns (uint256 p) {
        uint256 el = block.timestamp <= start ? 0 : block.timestamp - start;
        if (el > duration) el = duration;
        uint256 expected = ((MAX - FREE) * el) / duration;
        uint256 eff = nextId > FREE ? nextId - FREE : 0;
        p = basePrice;
        if (eff > expected) {
            uint256 d = eff - expected;
            uint256 s = d / STEP;
            if (s >= 8) {
                p = basePrice << 8;
            } else {
                p = basePrice << s;
                p += (p * (d % STEP)) / STEP;
            }
        }
    }

    function _paid(uint256 qty) private view returns (uint256) {
        uint256 f = freeLeft();
        return qty > f ? qty - f : 0;
    }

    /// Total to pay for qty punks, fee included (0 while free punks remain).
    function quote(uint256 qty) public view returns (uint256) {
        return (price() * _paid(qty) * (10000 + FEE_BPS)) / 10000;
    }

    function mint(address to, uint256 qty) external payable nonReentrant {
        require(block.timestamp >= start && block.timestamp <= start + duration, "mint closed");
        require(qty > 0 && nextId + qty <= MAX, "sold out");
        require(mintedBy[msg.sender] + qty <= maxPerWallet, "wallet cap");
        uint256 base = price() * _paid(qty);
        uint256 fee = (base * FEE_BPS) / 10000;
        require(msg.value >= base + fee, "not enough ETH");
        mintedBy[msg.sender] += qty;
        for (uint256 i; i < qty; i++) _safeMint(to, nextId++);
        if (base > 0) _send(treasury, base);
        if (fee > 0) _send(feeRecipient, fee);
        uint256 extra = msg.value - base - fee;
        if (extra > 0) _send(msg.sender, extra);
    }

    function _send(address to, uint256 amt) private {
        (bool ok, ) = to.call{value: amt}("");
        require(ok, "transfer failed");
    }

    function tokenURI(uint256 id) public view override returns (string memory) {
        _requireOwned(id);
        return string.concat(baseURI, id.toString(), ".json");
    }

    function setBaseURI(string calldata u) external onlyOwner { baseURI = u; }
    function setMaxPerWallet(uint256 n) external onlyOwner { maxPerWallet = n; }
    function setRecipients(address t, address f) external onlyOwner { treasury = t; feeRecipient = f; }
}
