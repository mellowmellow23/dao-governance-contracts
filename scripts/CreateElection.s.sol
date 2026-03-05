// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../contracts/VotingFactory.sol";

contract CreateElection is Script {
    function run() external {
        uint256 pk = vm.envUint("PRIVATE_KEY");
        address factoryAddr = vm.envAddress("FACTORY_ADDRESS");

        string[] memory proposals = new string[](2);
        proposals[0] = "Alice";
        proposals[1] = "Bob";

        address[] memory voters = new address[](2);
        voters[0] = vm.envAddress("VOTER1");
        voters[1] = vm.envAddress("VOTER2");

        uint64 start = uint64(block.timestamp + 60);   // starts in 1 minute
        uint64 end   = uint64(block.timestamp + 3600); // ends in 1 hour

        vm.startBroadcast(pk);
        VotingFactory(factoryAddr).createElectionWithConfig(proposals, voters, start, end);
        vm.stopBroadcast();
    }
}

