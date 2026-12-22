// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {TrophyNFT} from "../src/TrophyNFT.sol";

contract TrophyNFTTest is Test {
    TrophyNFT trophy;

    address owner = address(this);
    address minter = address(1);
    address recipient = address(2);
    address stranger = address(3);

    function setUp() public {
        trophy = new TrophyNFT(owner);
        trophy.setMinter(minter, true);
    }

    function testMintByAllowedMinter() public {
        vm.prank(minter);

        uint256 tokenId = trophy.mint(recipient);

        assertEq(tokenId, 0);
        assertEq(trophy.ownerOf(tokenId), recipient);
    }

    function testMintByNonMinterReverts() public {
        vm.prank(stranger);

        vm.expectRevert(TrophyNFT.NotMinter.selector);
        trophy.mint(recipient);
    }

    function testOwnerCanEnableAndDisableMinter() public {
        address anotherMinter = address(4);

        trophy.setMinter(anotherMinter, true);
        assertTrue(trophy.isMinter(anotherMinter));

        trophy.setMinter(anotherMinter, false);
        assertFalse(trophy.isMinter(anotherMinter));
    }

    function testNonOwnerCannotSetMinter() public {
        vm.prank(stranger);

        vm.expectRevert(abi.encodeWithSignature("OwnableUnauthorizedAccount(address)", stranger));

        trophy.setMinter(address(4), true);
    }

    function testTokenURI() public {
        vm.prank(minter);
        uint256 tokenId = trophy.mint(recipient);

        string memory uri = trophy.tokenURI(tokenId);
        bytes memory uriBytes = bytes(uri);
        bytes memory prefix = bytes("data:application/json;base64,");

        assertTrue(uriBytes.length > prefix.length);

        for (uint256 i = 0; i < prefix.length; i++) {
            assertEq(uint8(uriBytes[i]), uint8(prefix[i]));
        }
    }

    function testTokenURIForNonexistentTokenReverts() public {
        vm.expectRevert();
        trophy.tokenURI(0);
    }

    function testFuzzNonMinterCannotMint(address caller) public {
        vm.assume(!trophy.isMinter(caller));

        vm.prank(caller);
        vm.expectRevert(TrophyNFT.NotMinter.selector);
        trophy.mint(recipient);
    }

    function testFuzzTokenIdsAreSequential(uint8 count) public {
        vm.assume(count > 0 && count <= 20);

        for (uint256 i = 0; i < count; i++) {
            vm.prank(minter);
            uint256 tokenId = trophy.mint(recipient);

            assertEq(tokenId, i);
        }
    }
}
