//
//  EnvLoader.swift
//  Matchday
//
//  Created by Sahil Prasad on 15/12/26.
//

import Foundation

enum EnvLoader{
    //ek baar api fetch krke rkh leta h so that baar baar app reopen krne p fetch na krna pde
    private static let cachedValue: [String: String] = parsingEnvFile()
    
    //MARK: 1.Phle env wale finle ko dhundna
    private static func findEnvFile() -> String?{
        if let bundleURL = Bundle.main.url(forResource: ".env", withExtension: nil),
           let content = try?String(contentsOf: bundleURL, encoding: .utf8){
            return content
        }
        
        if let bundleURL = Bundle.main.url(forResource: "env", withExtension: nil),
           let content = try?String(contentsOf: bundleURL, encoding: .utf8){
            return content
        }
        return nil
            
    }
    
    //MARK: 2.Ab env wale file se key=value parse krna hai
    private static func parsingEnvFile() -> [String:String]{
        var result:[String:String] = [:]
        
        //1/Phle findEnvFIle se content lena hai
        guard let contents = findEnvFile() else{
            return result
        }
        
        for rawLine in contents.components(separatedBy: .newlines){
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if(line.hasPrefix("#") || line.isEmpty){
                continue
            }
            guard let equalsIndex = line.firstIndex(of: "=") else{
                continue
            }
            let key = line[..<equalsIndex].trimmingCharacters(in: .whitespacesAndNewlines)
            var value = line[line.index(after: equalsIndex)...].trimmingCharacters(in: .whitespacesAndNewlines)
            
            //ab agr value quotes k andar h toh usko hatana pdega
            if(value.hasPrefix("'") && value.hasSuffix("'")){
                value = String(value.dropFirst().dropLast())
            }
            
            //ab final key = value return krna hai
            if(!key.isEmpty && !value.isEmpty){
                result[key] = value
            }
        }
        return result
    }
    
    static func value(for key:String) -> String?{
        if let value = ProcessInfo.processInfo.environment[key], !value.isEmpty{
            return value
        }
        return cachedValue[key]
    }
    
    //Ab values lene ki baari
    static var sportAPIKey: String? {
        return value(for: "SPORT_API_KEY")
    }
    
    static var googleAPIKey:String?{
        return value(for: "GEMINI_API_KEY")
    }
    
    static var openAIKey:String?{
        return value(for:"OPENAI_API_KEY")
    }
    
}

