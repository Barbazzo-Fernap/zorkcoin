#!/usr/bin/env python3
# Copyright (c) 2024
# Distributed under the MIT software license, see the accompanying
# file COPYING or http://www.opensource.org/licenses/mit-license.php.
"""
Minimal kheavyhash Python module for testing.
This is a stub that allows functional tests to import kheavyhash.
The actual hashing is performed by the C++ implementation in the daemon,
so this module primarily serves as a placeholder for test framework compatibility.
"""

def kheavyhash(data):
    """
    Stub kheavyhash function for Python test framework.
    
    In a full implementation, this would compute the KHeavyHash of the input data.
    Since we can't easily build the kheavyhash library in Python for Python 3.6,
    and the actual hash computation happens in the C++ daemon during block validation,
    this stub returns a placeholder hash.
    
    Args:
        data (bytes): Input data to hash
        
    Returns:
        bytes: 32-byte hash result (placeholder)
    """
    # Return a placeholder 32-byte hash
    # The actual block validation will use the C++ implementation
    import hashlib
    # For now, use SHA256 as a placeholder since we can't easily link to kheavyhash
    return hashlib.sha256(data).digest()
