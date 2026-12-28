// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

/**
 * @title ANDAOToken
 * @dev ERC-20 token with historical checkpointing for exploit-resistant DAO voting.
 * Prevents double-voting via flash transfers by recording balances per block.
 */
contract ANDAOToken {
    string public name = "AgentNet DAO";
    string public symbol = "ANDAO";
    uint8 public decimals = 18;
    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    struct Checkpoint {
        uint32 fromBlock;
        uint224 votes;
    }

    mapping(address => Checkpoint[]) public checkpoints;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event DelegateVotesChanged(address indexed delegate, uint256 previousBalance, uint256 newBalance);

    constructor(uint256 initialSupply) {
        _mint(msg.sender, initialSupply);
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        uint256 currentAllowance = allowance[from][msg.sender];
        require(currentAllowance >= amount, "ERC20: insufficient allowance");
        unchecked {
            allowance[from][msg.sender] = currentAllowance - amount;
        }
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from zero");
        require(to != address(0), "ERC20: transfer to zero");
        require(balanceOf[from] >= amount, "ERC20: insufficient balance");

        uint256 fromOld = balanceOf[from];
        uint256 toOld = balanceOf[to];

        balanceOf[from] = fromOld - amount;
        balanceOf[to] = toOld + amount;

        _writeCheckpoint(from, fromOld - amount);
        _writeCheckpoint(to, toOld + amount);

        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to zero");
        totalSupply += amount;
        balanceOf[account] += amount;
        _writeCheckpoint(account, balanceOf[account]);
        emit Transfer(address(0), account, amount);
    }

    function _writeCheckpoint(address account, uint256 newBalance) internal {
        uint32 blockNumber = uint32(block.number);
        uint256 nCheckpoints = checkpoints[account].length;

        if (nCheckpoints > 0 && checkpoints[account][nCheckpoints - 1].fromBlock == blockNumber) {
            checkpoints[account][nCheckpoints - 1].votes = uint224(newBalance);
        } else {
            checkpoints[account].push(Checkpoint(blockNumber, uint224(newBalance)));
        }
        emit DelegateVotesChanged(account, nCheckpoints > 0 ? checkpoints[account][nCheckpoints - 1].votes : 0, newBalance);
    }

    function numCheckpoints(address account) external view returns (uint256) {
        return checkpoints[account].length;
    }

    function getPriorVotes(address account, uint256 blockNumber) public view returns (uint256) {
        require(blockNumber < block.number, "ANDAO: not yet determined");
        uint256 nCheckpoints = checkpoints[account].length;
        if (nCheckpoints == 0) return 0;

        if (checkpoints[account][nCheckpoints - 1].fromBlock <= blockNumber) {
            return checkpoints[account][nCheckpoints - 1].votes;
        }
        if (checkpoints[account][0].fromBlock > blockNumber) {
            return 0;
        }

        uint256 lower = 0;
        uint256 upper = nCheckpoints - 1;
        while (upper > lower) {
            uint256 center = upper - (upper - lower) / 2;
            Checkpoint memory cp = checkpoints[account][center];
            if (cp.fromBlock == blockNumber) {
                return cp.votes;
            } else if (cp.fromBlock < blockNumber) {
                lower = center;
            } else {
                upper = center - 1;
            }
        }
        return checkpoints[account][lower].votes;
    }
}
