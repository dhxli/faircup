// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

interface ITrophyNFT {
    function mint(address to) external returns (uint256);
}

contract Tournament is ReentrancyGuard {
    enum State {
        Registration,
        Active,
        Finished,
        Cancelled
    }

    error ZeroEntryFee();
    error InvalidRegistrationDeadline();

    address public immutable organizer;
    ITrophyNFT public immutable trophy;
    uint256 public immutable entryFee;
    uint64 public immutable registrationDeadline;

    State public state;
    uint256 public prizePool;
    address public champion;
    address public runnerUp;

    address[] private teams;
    mapping(address => string) public teamNames;

    constructor(address organizer_, address trophy_, uint256 entryFee_, uint64 registrationDeadline_) {
        if (entryFee_ == 0) revert ZeroEntryFee();
        if (registrationDeadline_ <= block.timestamp) revert InvalidRegistrationDeadline();

        organizer = organizer_;
        trophy = ITrophyNFT(trophy_);
        entryFee = entryFee_;
        registrationDeadline = registrationDeadline_;
        state = State.Registration;
    }
}
