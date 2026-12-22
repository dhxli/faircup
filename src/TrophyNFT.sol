// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import {Base64} from "@openzeppelin/contracts/utils/Base64.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";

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

    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);

        string memory json = string(
            abi.encodePacked(
                '{"name":"FairCup Trophy #',
                Strings.toString(tokenId),
                '","description":"Awarded to the winner of a FairCup tournament."}'
            )
        );

        return string(abi.encodePacked("data:application/json;base64,", Base64.encode(bytes(json))));
    }
}
