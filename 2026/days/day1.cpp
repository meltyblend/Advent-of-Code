#include <iostream>
#include <fstream>
#include <vector>
#include <unordered_map>
#include <queue>

int main(){
    std::ifstream file("data/day1data.txt");
    if(!file.is_open()){
        std::cerr << "error cannot open file\n";
        return 1;
    }

    std::vector<int> numbers;
    int num;

    // reading every integer regardless of spaces or new lines
    while(file >> num){
        numbers.push_back(num);
    }
    file.close();

        //------------solving part 1 begins here------------//
    int result = 1;
    // creating our frequency map
    std::unordered_map<int, int> frequency;

    for(auto i : numbers){
        frequency[i]++;
    }

    // max-heap approach
    std::priority_queue<std::pair<int, int>> myQueue;

    // pushing the frequency and number into the PQ
    for(const auto& [key, freq] : frequency){
        std::cout << key << ": " << freq << '\n';
        myQueue.push({freq, key});
    }

    int i = 0;

    // finds the 3 most frequent elements
    while(i != 3){
        std::cout << "num: " << myQueue.top().second<< " frequency: " << myQueue.top().first << '\n';
        std::cout << '\n';
        result *= myQueue.top().second;
        myQueue.pop();
        i++;
    }

        //------------solving part 2 begins here------------//


    // min-heap approach
    using Pair = std::pair<int, int>;
    std::priority_queue<Pair, std::vector<Pair>, std::greater<Pair>> myMinQueue;

    // pushing the frequency and number into the min-PQ
    for(const auto& [key, freq] : frequency){
        myMinQueue.push({freq, key});
    }

    int j = 0;
    int result_min = 1;

    // finds the 3 most frequent elements
    while(j != 3){
        std::cout << "num: " << myMinQueue.top().second<< " frequency: " << myMinQueue.top().first << '\n';
        std::cout << '\n';
        result_min *= myMinQueue.top().second;
        myMinQueue.pop();
        j++;
    }

    std::cout << "The prodcut of the three most frequent numbers: " << result << '\n';
    std::cout << "The prodcut of the three least frequent numbers: " << result_min;

    return 0;
}
