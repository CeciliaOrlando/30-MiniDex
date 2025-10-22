// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface IERC20 {
    function transfer(address recipient, uint256 amount) external returns (bool);
    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

contract MiniDex {
    
    IERC20 public immutable i_tokenA;
    IERC20 public immutable i_tokenB;
    
    uint256 private constant FEE_RATE = 3; 
    uint256 private constant FEE_DENOMINATOR = 1000; 
    
    constructor(address _tokenA, address _tokenB) {
        require(_tokenA != address(0) && _tokenB != address(0), "Invalid token addresses");
        i_tokenA = IERC20(_tokenA);
        i_tokenB = IERC20(_tokenB);
    }

    function addLiquidity(uint256 amountA, uint256 amountB) public {
        require(amountA > 0 && amountB > 0, "Amounts must be > 0");
        
        uint256 reserveA = i_tokenA.balanceOf(address(this));
        uint256 reserveB = i_tokenB.balanceOf(address(this));

        if (reserveA > 0 || reserveB > 0) {
            require(
                (amountA * reserveB) / reserveA == amountB,
                "The deposit must maintain the current price ratio."
            );
        }

        require(i_tokenA.transferFrom(msg.sender, address(this), amountA), "Transfer A failed");
        require(i_tokenB.transferFrom(msg.sender, address(this), amountB), "Transfer B failed");
    }

    function swapAForB(uint256 amountInA) public returns (uint256 amountOutB) {
        require(amountInA > 0, "Amount must be > 0");
        
        uint256 reserveA = i_tokenA.balanceOf(address(this));
        uint256 reserveB = i_tokenB.balanceOf(address(this));
        
        require(reserveA > 0 && reserveB > 0, "Pool has no liquidity");

        uint256 k = reserveA * reserveB;
        
        uint256 amountAAfterFees = amountInA * (FEE_DENOMINATOR - FEE_RATE) / FEE_DENOMINATOR;
        
        uint256 newReserveA = reserveA + amountAAfterFees;
        
        uint256 newReserveB = k / newReserveA;
        
        amountOutB = reserveB - newReserveB;
        
        require(amountOutB > 0, "Insufficient output amount");
        
        require(i_tokenA.transferFrom(msg.sender, address(this), amountInA), "Transfer In failed");
        
        require(i_tokenB.transfer(msg.sender, amountOutB), "Transfer Out failed");
    }
    
    function getReserves() public view returns (uint256 reserveA, uint256 reserveB) {
        return (i_tokenA.balanceOf(address(this)), i_tokenB.balanceOf(address(this)));
    }
}