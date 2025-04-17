from langchain.llms.openai import OpenAI
from langchain.prompts import ChatMessagePromptTemplate
from yaml import FullLoader, load

x = ChatMessagePromptTemplate.from_template("Hello, world!")
y = ChatMessagePromptTemplate.from_template("You are a helpful assistant.")

llm = OpenAI(model="gpt-3.5-turbo")

chain = x | y | llm

print(chain.invoke("Hello, world!"))

with open("a.yaml", "r") as f:
    data = load(f, Loader=FullLoader)

print(data)
