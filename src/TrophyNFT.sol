// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract TrophyNFT is ERC721, Ownable {
    mapping(address => bool) public isMinter;

    uint256 private nextTokenId;

    event MinterSet(address indexed minter, bool allowed);

    error NotMinter();

    constructor(address initialOwner) ERC721("FairCup Trophy", "FCT") Ownable(initialOwner) {}

    function setMinter(address minter, bool allowed) external onlyOwner {
        isMinter[minter] = allowed;
        emit MinterSet(minter, allowed);
    }

    function mint(address to) external returns (uint256 tokenId) {
        if (!isMinter[msg.sender]) revert NotMinter();

        tokenId = nextTokenId;
        nextTokenId++;

        _safeMint(to, tokenId);
    }
}
