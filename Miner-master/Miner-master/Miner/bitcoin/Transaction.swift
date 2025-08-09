//
//  Transaction.swift
//  Miner
//
//  Created by Stevie Hetelekides on 9/15/14.
//  Copyright (c) 2014 Expetelek. All rights reserved.
//

import Foundation

/// Errors that can occur during transaction parsing or validation.
enum TransactionError: Error, LocalizedError {
    case invalidData
    case invalidInputCount
    case invalidOutputCount
    case invalidLockTime

    var errorDescription: String? {
        switch self {
        case .invalidData: return "Transaction data is invalid or incomplete."
        case .invalidInputCount: return "Transaction has an invalid number of inputs."
        case .invalidOutputCount: return "Transaction has an invalid number of outputs."
        case .invalidLockTime: return "Transaction has an invalid lock time."
        }
    }
}

/// Represents a Bitcoin transaction, including inputs, outputs, and lock time.
final class Transaction: DataObjectProtocol, Equatable, CustomStringConvertible {
    /// Transaction version (default: 1)
    private(set) var version: UInt32 = 1
    /// Transaction inputs
    private(set) var inputs: [Input] = []
    /// Transaction outputs
    private(set) var outputs: [Output] = []
    /// Transaction lock time
    private(set) var lockTime: UInt32 = 0

    /// Number of inputs
    var inputCount: Int { inputs.count }
    /// Number of outputs
    var outputCount: Int { outputs.count }

    /// Human-readable description for debugging.
    var description: String {
        "Transaction(version: \(version), inputs: \(inputs), outputs: \(outputs), lockTime: \(lockTime))"
    }

    /// Initializes an empty transaction.
    init() {}

    /// Initializes a transaction from raw binary data.
    /// - Parameter rawData: The raw transaction data.
    /// - Throws: An error if parsing fails.
    required init(rawData: Data) throws {
        var offset = 0

        // Parse version
        guard rawData.count >= 4 else { throw TransactionError.invalidData }
        version = rawData.withUnsafeBytes { $0.load(fromByteOffset: 0, as: UInt32.self) }
        offset += 4

        // Parse input count
        let (inputCount, inputCountLength) = try VariableLengthInteger.parse(from: rawData, offset: offset)
        offset += inputCountLength

        // Parse inputs
        for _ in 0..<inputCount {
            let input = try Input(rawData: rawData, offset: &offset)
            inputs.append(input)
        }

        // Parse output count
        let (outputCount, outputCountLength) = try VariableLengthInteger.parse(from: rawData, offset: offset)
        offset += outputCountLength

        // Parse outputs
        for _ in 0..<outputCount {
            let output = try Output(rawData: rawData, offset: &offset)
            outputs.append(output)
        }

        // Parse lock time
        guard rawData.count >= offset + 4 else { throw TransactionError.invalidData }
        lockTime = rawData.withUnsafeBytes { $0.load(fromByteOffset: offset, as: UInt32.self) }
    }

    /// The total length of the transaction in bytes.
    var transactionLength: Int {
        var length = 4 // version
        length += VariableLengthInteger.length(for: inputs.count)
        length += inputs.reduce(0) { $0 + $1.inputLength }
        length += VariableLengthInteger.length(for: outputs.count)
        length += outputs.reduce(0) { $0 + $1.outputLength }
        length += 4 // lockTime
        return length
    }

    /// Serializes the transaction to raw binary data.
    var rawData: Data {
        var data = Data()
        var v = version
        data.append(Data(bytes: &v, count: 4))
        data.append(VariableLengthInteger(value: inputs.count).rawData)
        for input in inputs {
            data.append(input.rawData)
        }
        data.append(VariableLengthInteger(value: outputs.count).rawData)
        for output in outputs {
            data.append(output.rawData)
        }
        var lt = lockTime
        data.append(Data(bytes: &lt, count: 4))
        return data
    }

    /// Validates the transaction structure.
    /// - Throws: TransactionError if invalid.
    func validate() throws {
        if inputs.isEmpty { throw TransactionError.invalidInputCount }
        if outputs.isEmpty { throw TransactionError.invalidOutputCount }
        // Add more validation as needed (e.g., lockTime, input/output scripts, etc.)
    }

    /// Factory method for a coinbase transaction.
    static func coinbase(output: Output, lockTime: UInt32 = 0) -> Transaction {
        let tx = Transaction()
        tx.inputs = [Input.coinbase()]
        tx.outputs = [output]
        tx.lockTime = lockTime
        return tx
    }

    /// Factory method for a standard transaction.
    static func standard(inputs: [Input], outputs: [Output], lockTime: UInt32 = 0) -> Transaction {
        let tx = Transaction()
        tx.inputs = inputs
        tx.outputs = outputs
        tx.lockTime = lockTime
        return tx
    }

    /// Equatable conformance.
    static func == (lhs: Transaction, rhs: Transaction) -> Bool {
        lhs.version == rhs.version &&
        lhs.inputs == rhs.inputs &&
        lhs.outputs == rhs.outputs &&
        lhs.lockTime == rhs.lockTime
    }
}